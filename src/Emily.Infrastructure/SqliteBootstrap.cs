using Microsoft.Data.Sqlite;
using System.Globalization;
using System.Security.Cryptography;
using System.Diagnostics;
using Emily.Application;
namespace Emily.Infrastructure;
public sealed class SqliteBootstrap : IDatabaseBootstrap
{
    private readonly string path, scripts;
    private volatile bool initialized;

    internal SqliteConnection OpenExisting()
    {
        if (!initialized) throw new InvalidOperationException("Database startup required");
        return Open(path, SqliteOpenMode.ReadWrite);
    }
    public SqliteBootstrap(string path, string scripts) { this.path = Path.GetFullPath(path); this.scripts = scripts; }
    private sealed record Migration(int Version, string Name, string Sql, string Hash);
    public DatabaseStatus Initialize()
    {
        initialized = false;
        SQLitePCL.Batteries_V2.Init();
        Directory.CreateDirectory(Path.GetDirectoryName(path)!);
        using var gate = new FileStream(path + ".migration.lock", FileMode.OpenOrCreate, FileAccess.ReadWrite, FileShare.None);
        var files = Directory.GetFiles(scripts, "V*.sql").OrderBy(x => x, StringComparer.Ordinal).ToArray();
        if (files.Length != 11) throw new InvalidOperationException("Expected 11 approved migrations");
        var migrations = files.Select((f,i) => {
            var name = Path.GetFileNameWithoutExtension(f);
            if (!name.StartsWith($"V{i+1:D3}_", StringComparison.Ordinal)) throw new InvalidOperationException("Migration order");
            var bytes = File.ReadAllBytes(f);
            return new Migration(i+1,name, System.Text.Encoding.UTF8.GetString(bytes), Convert.ToHexString(SHA256.HashData(bytes)).ToLowerInvariant());
        }).ToArray();
        bool existing = File.Exists(path) && new FileInfo(path).Length > 0;
        using var c = Open(path);
        if (Scalar(c,"PRAGMA journal_mode=WAL") != "wal") throw new InvalidOperationException("WAL unavailable");
        Exec(c,"PRAGMA synchronous=FULL");
        // Non-deferred transaction: reserve the writer before inspecting the ledger.
        using var tx = c.BeginTransaction(deferred: false);
        bool ledger = Scalar(c,"SELECT count(*) FROM sqlite_schema WHERE type='table' AND name='schema_migrations'",tx) == "1";
        var applied = new List<(long,string,string)>();
        if (ledger) {
            using var cmd = c.CreateCommand(); cmd.Transaction=tx; cmd.CommandText="SELECT version,name,checksum FROM schema_migrations ORDER BY version";
            using var r=cmd.ExecuteReader(); while(r.Read()) applied.Add((r.GetInt64(0),r.GetString(1),r.GetString(2)));
        }
        if ((!ledger && Scalar(c,"SELECT count(*) FROM sqlite_schema WHERE name NOT LIKE 'sqlite_%'",tx)!="0") || (ledger && applied.Count==0)) throw new InvalidOperationException("Unversioned database");
        if (applied.Count>migrations.Length || applied.Where((a,i)=>a!=((long)migrations[i].Version,migrations[i].Name,migrations[i].Hash)).Any()) throw new InvalidOperationException("Migration drift or unknown version");
        if(existing && applied.Count<migrations.Length) {
            // Separate read connection sees the committed pre-migration state in WAL.
            var dir=Path.Combine(Path.GetDirectoryName(path)!,"backups"); Directory.CreateDirectory(dir);
            using var source=Open(path); using var backup=Open(Path.Combine(dir,$"pre-migration-{Guid.NewGuid():N}.db"));
            source.BackupDatabase(backup); Integrity(backup,null);
        }
        foreach(var m in migrations.Skip(applied.Count)) {
            var sw=Stopwatch.StartNew(); Exec(c,m.Sql,tx);
            using var cmd=c.CreateCommand(); cmd.Transaction=tx; cmd.CommandText="INSERT INTO schema_migrations VALUES ($v,$n,$h,$a,$ms)";
            cmd.Parameters.AddWithValue("$v",m.Version); cmd.Parameters.AddWithValue("$n",m.Name); cmd.Parameters.AddWithValue("$h",m.Hash);
            cmd.Parameters.AddWithValue("$a",DateTime.UtcNow.ToString("yyyy-MM-ddTHH:mm:ssZ",CultureInfo.InvariantCulture)); cmd.Parameters.AddWithValue("$ms",sw.ElapsedMilliseconds); cmd.ExecuteNonQuery();
        }
        Integrity(c,tx);
        tx.Commit();
        var status = new DatabaseStatus(migrations.Length,Scalar(c,"SELECT sqlite_version()"));
        initialized = true;
        return status;
    }
    private static SqliteConnection Open(string path, SqliteOpenMode mode = SqliteOpenMode.ReadWriteCreate)
    {
        var c = new SqliteConnection(new SqliteConnectionStringBuilder {
            DataSource = path, Mode = mode, Pooling = false, DefaultTimeout = 5
        }.ToString());
        try
        {
            c.Open();
            Exec(c, "PRAGMA foreign_keys=ON; PRAGMA busy_timeout=5000; PRAGMA synchronous=FULL;");
            if (mode == SqliteOpenMode.ReadWrite && Scalar(c,"PRAGMA journal_mode") != "wal")
                throw new InvalidOperationException("WAL unavailable");
            return c;
        }
        catch { c.Dispose(); throw; }
    }
    private static void Exec(SqliteConnection c,string sql,SqliteTransaction? t=null) { using var cmd=c.CreateCommand(); cmd.Transaction=t; cmd.CommandText=sql; cmd.ExecuteNonQuery(); }
    private static string Scalar(SqliteConnection c,string sql,SqliteTransaction? t=null) { using var cmd=c.CreateCommand(); cmd.Transaction=t; cmd.CommandText=sql; return Convert.ToString(cmd.ExecuteScalar(),CultureInfo.InvariantCulture) ?? ""; }
    private static void Integrity(SqliteConnection c,SqliteTransaction? t) { if(Scalar(c,"PRAGMA integrity_check",t)!="ok" || Scalar(c,"PRAGMA foreign_key_check",t)!="") throw new InvalidOperationException("Database integrity failure"); }
}
