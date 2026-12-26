using Microsoft.Data.Sqlite;
using Emily.Infrastructure;
using Emily.Domain;
using Emily.Application;
if (args.Length == 3 && args[0] == "--ft07-worker")
{
    StorageProcessChecks.Worker(Guid.ParseExact(args[1], "N"), args[2]);
    return;
}
var root=Path.Combine(Path.GetTempPath(),"emily-smoke-"+Guid.NewGuid().ToString("N")); Directory.CreateDirectory(root);
var scripts=Path.Combine(AppContext.BaseDirectory,"migrations");
var path=Path.Combine(root,"test.db");
void Check(bool ok,string label) { if(!ok) throw new Exception(label); Console.WriteLine(label+" PASS"); }
try {
    Check(new FarmIdentity("test").SaveId=="test","Domain identity");
    try { _=new FarmIdentity(" "); throw new Exception("Accepted empty ID"); } catch(ArgumentException) { Console.WriteLine("Reject empty ID PASS"); }
    var bootstrap=new SqliteBootstrap(path,scripts);
    Check(bootstrap.Initialize().SchemaVersion==11,"Fresh migrations");
    Check(bootstrap.Initialize().SchemaVersion==11,"Idempotent restart");
    using(var c=new SqliteConnection(new SqliteConnectionStringBuilder { DataSource=path,Pooling=false }.ToString())) { c.Open(); using var cmd=c.CreateCommand(); cmd.CommandText="SELECT count(*) FROM sqlite_schema WHERE type='table' AND name NOT LIKE 'sqlite_%'"; Check(Convert.ToInt64(cmd.ExecuteScalar())==54,"Table count"); cmd.CommandText="UPDATE schema_migrations SET checksum='wrong' WHERE version=1"; cmd.ExecuteNonQuery(); }
    try { bootstrap.Initialize(); throw new Exception("Accepted drift"); } catch(InvalidOperationException ex) when(ex.Message.Contains("drift")) { Console.WriteLine("Reject checksum drift PASS"); }
    var configPath=Path.Combine(root,"config.json");
    var configService=new LocalConfiguration(configPath,_=>null);
    Check(configService.LoadOrCreate().CommunicationMode=="disabled","Configuration safe default");
    Check(configService.Inspect(configService.LoadOrCreate()).CredentialsReady,"Disabled requires no credentials");
    var gateway=new FoundationConfig { CommunicationMode="gateway",DiscordGuildId="123",DiscordChannelId="456" };
    Check(!configService.Inspect(gateway).CredentialsReady,"Missing token");
    Check(new LocalConfiguration(configPath,k=>k=="EMILY_DISCORD_TOKEN"?"fake-token":null).Inspect(gateway).CredentialsReady,"Token presence only");
    var webhook=new FoundationConfig { CommunicationMode="webhook" };
    Check(new LocalConfiguration(configPath,_=>"https://discord.com/api/webhooks/123/fake-token").Inspect(webhook).CredentialsReady,"Webhook format");
    Check(!new LocalConfiguration(configPath,_=>"https://discord.com.evil.example/api/webhooks/123/fake-token").Inspect(webhook).CredentialsReady,"Reject foreign webhook host");
    File.WriteAllText(configPath,"{\"panelRefreshSeconds\":10}");
    try { configService.LoadOrCreate(); throw new Exception("Accepted invalid interval"); } catch(InvalidOperationException) { Console.WriteLine("Reject invalid interval PASS"); }
    Check(File.ReadAllText(configPath)=="{\"panelRefreshSeconds\":10}","Preserve invalid config for correction");
    File.WriteAllText(configPath,"{\"token\":\"fake\"}");
    try { configService.LoadOrCreate(); throw new Exception("Accepted secret field"); } catch(InvalidOperationException) { Console.WriteLine("Reject secret field PASS"); }
    DiscordChecks.Run(configPath, Check);
    await TransportChecks.Run(Check);
    await HostChecks.Run(Check);
    await FarmChecks.Run(Check);
    await DiagnosticChecks.Run(root, scripts, Check);
    await StorageChecks.Run(root, scripts, Check);
    await StorageProcessChecks.Run(root, Check);
    await FoundationIntegrationChecks.Run(root, scripts, Check);
    Console.WriteLine("FOUNDATION SMOKE PASS");
} finally { Directory.Delete(root,true); }
