package org.scholarchain.storage

import org.scholarchain.core.ScholarChainConfig
import org.scholarchain.storage.aws.{
  AwsClients,
  AwsErrors,
  DynamoItemTable,
  NeptuneBulkLoader,
  NeptuneCypherExecutor,
  NeptuneLoadSettings,
  S3ObjectStore,
  S3VectorsBackend
}
import org.scholarchain.storage.fake.{
  FakeGraphLoader,
  FileGraph,
  FileItemTable,
  FileVectorBackend,
  FileObjectStore,
  InMemoryGraph,
  InMemoryItemTable,
  InMemoryObjectStore,
  InMemoryVectorBackend,
  UriFileSource
}
import software.amazon.awssdk.services.dynamodb.DynamoDbClient
import software.amazon.awssdk.services.dynamodb.model.{AttributeValue, DeleteItemRequest}
import software.amazon.awssdk.services.neptunedata.NeptunedataClient
import software.amazon.awssdk.services.neptunedata.model.ExecuteOpenCypherQueryRequest
import software.amazon.awssdk.services.s3.S3Client
import software.amazon.awssdk.services.s3.model.DeleteObjectRequest
import software.amazon.awssdk.services.s3vectors.S3VectorsClient
import software.amazon.awssdk.services.s3vectors.model.DeleteVectorsRequest

import java.nio.charset.StandardCharsets
import java.nio.file.Path
import java.time.Instant
import java.util.UUID
import java.util.concurrent.atomic.AtomicInteger
import scala.collection.mutable.ListBuffer
import scala.jdk.CollectionConverters._

/** What the contract suite needs: the object store, the five table ports, the graph loader and
  * reader, the vector store, a clock, unique IDs, and a cleanup. The same suite runs over the fakes
  * and over the AWS adapters.
  */
trait StoreHarness {
  def objects: ObjectStore
  def bucket: String
  def purpose: String
  def ports: DynamoPorts
  def now: Instant

  def graphLoader: GraphLoader
  def graphReader: GraphReader

  /** Puts a vertex CSV and an edge CSV of one run where the graph loader can read them, and returns
    * the source URIs (vertices directory, edges directory).
    */
  def stageGraph(
      run: String,
      vertexFiles: Map[String, String],
      edgeFiles: Map[String, String]
  ): (String, String)

  /** Milliseconds between polls of a graph load job. 0 for the fakes. */
  def pollMillis: Long

  def vectors: VectorStore
  def vectorIndex: String

  /** The embedding dimension of the vector index. */
  def dimension: Int

  /** A unique identifier for this test. The AWS harness starts every ID with `it-`. */
  def id(name: String): String

  /** Removes what the test wrote. The AWS harness removes only its own `it-` items. */
  def cleanup(): Unit
}

final class FakeStoreHarness(
    val objects: ObjectStore,
    tables: Map[String, ItemTable],
    val graphLoader: GraphLoader,
    val graphReader: GraphReader,
    val vectors: VectorStore,
    val now: Instant = Instant.parse("2026-11-20T12:00:00Z")
) extends StoreHarness {
  private val counter = new AtomicInteger(0)
  val bucket = "fake-bucket"
  val purpose = "reports"
  val pollMillis = 0L
  val vectorIndex = "researcher-profile-v1"
  val dimension = FakeStoreHarness.Dim
  val ports: DynamoPorts = DynamoPorts.over(
    tables("RunLedger"),
    tables("EntityLinkCache"),
    tables("QuerySession"),
    tables("EvidenceBundle"),
    tables("ArtifactRegistry"),
    () => now
  )

  def stageGraph(
      run: String,
      vertexFiles: Map[String, String],
      edgeFiles: Map[String, String]
  ): (String, String) = {
    def put(dir: String, files: Map[String, String]): String = {
      files.foreach { case (name, text) =>
        objects.putIfAbsent(
          bucket,
          ObjectKeys.runKey("graph", run, "export/neptune/" + dir + "/" + name),
          text.getBytes(StandardCharsets.UTF_8),
          "contract"
        )
      }
      "s3://" + bucket + "/" + ObjectKeys.runKey("graph", run, "export/neptune/" + dir) + "/"
    }
    (put("vertices", vertexFiles), put("edges", edgeFiles))
  }

  def id(name: String): String = "fake-" + name + "-" + counter.incrementAndGet()
  def cleanup(): Unit = ()
}

object FakeStoreHarness {
  val Dim = 4

  private def vectorStore(backend: VectorIndexBackend = new InMemoryVectorBackend): VectorStore =
    new BackedVectorStore(
      backend,
      Set("researcher-profile-v1"),
      new VectorValidator(Dim),
      VectorLimits.MaxBatchVectors,
      TestConfig.cfg.storage.batch.getVectors,
      TestRetry.policy(new RecordingSleeper),
      _ => false
    )

  def inMemory(): FakeStoreHarness = {
    val objects = new InMemoryObjectStore
    val graph = new InMemoryGraph(maxPathLength = 4)
    new FakeStoreHarness(
      objects,
      TableSchemas.all.map(s => s.logicalName -> (new InMemoryItemTable(s, 25): ItemTable)).toMap,
      new FakeGraphLoader(graph, objects, strictSingle = true),
      graph,
      vectorStore()
    )
  }

  def fileBacked(dir: Path): FakeStoreHarness = {
    val objects = new FileObjectStore(dir.resolve("objects"))
    val graph = FileGraph.open(dir, 4, new UriFileSource(objects))
    new FakeStoreHarness(
      objects,
      TableSchemas.all
        .map(s => s.logicalName -> (FileItemTable.open(s, 25, dir.resolve("tables")): ItemTable))
        .toMap,
      graph.loader,
      graph.reader,
      vectorStore(new FileVectorBackend(dir))
    )
  }
}

/** Remembers the keys written, so the AWS harness can remove exactly those. */
private final class RecordingObjectStore(inner: ObjectStore, record: (String, String) => Unit)
    extends ObjectStore {
  // Record only after the store accepted the key: a key it refuses before any call (such as "a//b")
  // was never written, and cleanup's own key check would refuse it (found on AWS Emulator, 2026-11-30).
  def putIfAbsent(b: String, k: String, bytes: Array[Byte], s: String): ObjectPutResult = {
    val r = inner.putIfAbsent(b, k, bytes, s)
    record(b, k)
    r
  }
  def head(b: String, k: String): Option[ObjectMeta] = inner.head(b, k)
  def get(b: String, k: String): Option[StoredObject] = inner.get(b, k)
  def list(b: String, p: String, l: Int): List[ObjectEntry] = inner.list(b, p, l)
}

private final class RecordingItemTable(inner: ItemTable, record: Key => Unit) extends ItemTable {
  def schema: TableSchema = inner.schema
  def putIfAbsent(item: Items.Item): PutOutcome = {
    record(schema.keyOf(item)); inner.putIfAbsent(item)
  }
  def put(item: Items.Item): Unit = { record(schema.keyOf(item)); inner.put(item) }
  def get(key: Key): Option[Items.Item] = inner.get(key)
  def update(key: Key, set: Items.Item, expect: Items.Item): UpdateOutcome =
    inner.update(key, set, expect)
  def batchPut(items: Seq[Items.Item]): BatchPutResult = {
    items.foreach(i => record(schema.keyOf(i)))
    inner.batchPut(items)
  }
  def queryPartition(h: String, l: Int): List[Items.Item] = inner.queryPartition(h, l)
  def queryIndex(ix: String, h: String, l: Int): List[Items.Item] = inner.queryIndex(ix, h, l)
}

private final class RecordingVectorBackend(
    inner: VectorIndexBackend,
    record: (String, String) => Unit
) extends VectorIndexBackend {
  def getVectors(index: String, keys: Seq[String]): Map[String, VectorMetadata] =
    inner.getVectors(index, keys)
  def putVectors(index: String, batch: Seq[VectorRecord]): Unit = {
    batch.foreach(v => record(index, v.key))
    inner.putVectors(index, batch)
  }
  def query(index: String, v: IndexedSeq[Float], k: Int, f: Option[MetaFilter]): List[VectorHit] =
    inner.query(index, v, k, f)
}

/** The integration-profile harness (L13). Built only when the suite is enabled. Every ID starts
  * with `it-`. `cleanup` removes only what this harness wrote: S3 objects under a `run=it-` key,
  * DynamoDB items whose partition key starts with `it-`, vectors whose key holds `:it-`, and graph
  * vertices whose `runId` starts with `it-`. It refuses anything else. The graph cleanup is a
  * parameterized `DETACH DELETE` in this test class only: no production class can delete.
  */
final class AwsStoreHarness(cfg: ScholarChainConfig) extends StoreHarness {
  import AwsStoreHarness._

  private val s3: S3Client = AwsClients.s3(cfg.storage.region)
  private val ddb: DynamoDbClient = AwsClients.dynamoDb(cfg.storage.region)
  private val retry = RetryPolicy(cfg.storage.retry)
  private val writtenObjects = ListBuffer.empty[(String, String)]
  private val writtenItems = ListBuffer.empty[(String, TableSchema, Key)]
  private val writtenVectors = ListBuffer.empty[(String, String)]
  private val graphRuns = ListBuffer.empty[String]

  val bucket: String = cfg.storage.buckets.reports
  val purpose: String = "reports"
  val objects: ObjectStore =
    new RecordingObjectStore(new S3ObjectStore(s3, retry), (b, k) => writtenObjects += ((b, k)))

  private def table(name: String, schema: TableSchema): ItemTable =
    new RecordingItemTable(
      new DynamoItemTable(ddb, name, schema, cfg.storage.batch.dynamoWrite, retry),
      key => writtenItems += ((name, schema, key))
    )

  val ports: DynamoPorts = DynamoPorts.over(
    table(cfg.storage.runLedgerTable, TableSchemas.RunLedger),
    table(cfg.storage.entityLinkCacheTable, TableSchemas.EntityLinkCache),
    table(cfg.storage.querySessionTable, TableSchemas.QuerySession),
    table(cfg.storage.evidenceBundleTable, TableSchemas.EvidenceBundle),
    table(cfg.storage.artifactRegistryTable, TableSchemas.ArtifactRegistry),
    () => Instant.now()
  )

  // ---- graph (Neptune). The clients are built on first use, so tests that need no graph need no cluster.
  private lazy val neptune: NeptunedataClient =
    AwsClients.neptuneData(cfg.storage.region, cfg.storage.neptuneEndpoint, cfg.storage.neptunePort)
  lazy val graphLoader: GraphLoader = new NeptuneBulkLoader(
    neptune,
    NeptuneLoadSettings(
      cfg.storage.region,
      cfg.storage.neptuneLoadRoleArn,
      cfg.storage.neptune.loaderParallelism
    ),
    retry
  )
  lazy val graphReader: GraphReader = new CypherGraphReader(
    new NeptuneCypherExecutor(neptune, retry, cfg.rag.limits.graphTimeoutMs.toLong),
    new CypherTemplates(cfg.algorithms.bridge.maxPathLength, cfg.spark.windows)
  )
  val pollMillis: Long = cfg.storage.neptune.pollIntervalSeconds * 1000L

  def stageGraph(
      run: String,
      vertexFiles: Map[String, String],
      edgeFiles: Map[String, String]
  ): (String, String) = {
    require(run.startsWith(Prefix), "graph runs of the integration suite start with it-")
    graphRuns += run
    val b = cfg.storage.buckets.graph
    def put(dir: String, files: Map[String, String]): String = {
      files.foreach { case (name, text) =>
        objects.putIfAbsent(
          b,
          ObjectKeys.runKey("graph", run, "export/neptune/" + dir + "/" + name),
          text.getBytes(StandardCharsets.UTF_8),
          "contract"
        )
      }
      "s3://" + b + "/" + ObjectKeys.runKey("graph", run, "export/neptune/" + dir) + "/"
    }
    (put("vertices", vertexFiles), put("edges", edgeFiles))
  }

  // ---- vectors (S3 Vectors)
  private lazy val s3v: S3VectorsClient = AwsClients.s3Vectors(cfg.storage.region)
  val vectorIndex: String = cfg.storage.vectorIndexes.researcherProfile
  val dimension: Int = cfg.embedding.dimension
  lazy val vectors: VectorStore = new BackedVectorStore(
    new RecordingVectorBackend(
      new S3VectorsBackend(s3v, cfg.storage.vectorBucket),
      (i, k) => writtenVectors += ((i, k))
    ),
    VectorIndexNames.all(cfg.storage.vectorIndexes),
    new VectorValidator(cfg.embedding.dimension),
    cfg.storage.batch.s3VectorsPut,
    cfg.storage.batch.getVectors,
    retry,
    AwsErrors.isTransient
  )

  def now: Instant = Instant.now()
  def id(name: String): String = Prefix + name + "-" + UUID.randomUUID().toString.take(8)

  def cleanup(): Unit = {
    writtenObjects.distinct.foreach { case (b, k) =>
      if (!k.contains("/run=" + Prefix)) throw new IllegalStateException("refusing to remove " + k)
      s3.deleteObject(DeleteObjectRequest.builder().bucket(b).key(k).build())
    }
    writtenItems.distinct.foreach { case (name, schema, key) =>
      if (!key.hash.startsWith(Prefix))
        throw new IllegalStateException("refusing to remove item " + key.hash)
      val k = Map(schema.hashKey -> AttributeValue.builder().s(key.hash).build()) ++
        schema.rangeKey.zip(key.range).map { case (n, v) =>
          n -> AttributeValue.builder().s(v).build()
        }
      ddb.deleteItem(DeleteItemRequest.builder().tableName(name).key(k.asJava).build())
    }
    writtenVectors.distinct.groupBy(_._1).foreach { case (index, entries) =>
      val keys = entries.map(_._2)
      keys.foreach(k =>
        if (!k.contains(":" + Prefix))
          throw new IllegalStateException("refusing to remove vector " + k)
      )
      s3v.deleteVectors(
        DeleteVectorsRequest
          .builder()
          .vectorBucketName(cfg.storage.vectorBucket)
          .indexName(index)
          .keys(keys.asJava)
          .build()
      )
    }
    graphRuns.distinct.foreach { run =>
      if (!run.startsWith(Prefix))
        throw new IllegalStateException("refusing to remove graph run " + run)
      neptune.executeOpenCypherQuery(
        ExecuteOpenCypherQueryRequest
          .builder()
          .openCypherQuery("MATCH (n) WHERE n.runId = $runId DETACH DELETE n")
          .parameters(ParamsJson.write(Map("runId" -> ParamValue.Text(run))))
          .build()
      )
    }
    s3.close()
    ddb.close()
    if (writtenVectors.nonEmpty) s3v.close()
    if (graphRuns.nonEmpty) neptune.close()
  }
}

object AwsStoreHarness {
  val Prefix = "it-"

  /** The integration suite runs only when both are set (L13). */
  def enabled: Boolean =
    sys.env.get("SCHOLARCHAIN_AWS_IT").contains("1") &&
      sys.env.get("AWS_PROFILE").exists(_.nonEmpty)
}
