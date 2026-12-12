"""Tests use exclusively simulated upstream; HTTP round-trip is loopback only."""
import copy, json, pathlib, sqlite3, tempfile, threading, time, unittest, urllib.request, urllib.error
import gateway as g
TOKEN="synthetic-test-token-not-a-real-secret-1234567890"
SUBJECT="123456"
SESSION="00000000-0000-4000-8000-000000000001"
MODEL="openai:gpt-5.4-mini"
NANO="openai:gpt-5.4-nano"
def completion(text="สวัสดี",usage=True):
    d={"choices":[{"finish_reason":"stop","message":{"role":"assistant","content":text}}]}
    if usage:d["usage"]={"prompt_tokens":42,"completion_tokens":12,"total_tokens":54,"completion_tokens_details":{"reasoning_tokens":3}}
    return d
class Fake:
    def __init__(self):self.ids={"gpt-5.4-mini","gpt-5.4-nano",g.MODERATION_MODEL};self.discoveries=0;self.calls=[];self.result=completion();self.error=None;self.moderations=[];self.block_moderation_at=None
    def discover(self,p):self.discoveries+=1;assert p=="openai";return self.ids
    def moderate(self,texts):
        self.moderations.append(texts)
        if len(self.moderations)==self.block_moderation_at:raise g.Fault("DENIED",403)
    def generate(self,p,body):
        self.calls.append((p,body))
        if self.error:raise self.error
        return self.result
def envelope(n=1,model="gpt-5.4-mini",text="Hello"):
    return {"session":SESSION,"requestId":f"request-{n}","format":"openai-chat","model":model,"body":{"model":model,
      "messages":[{"role":"developer","content":"Answer helpfully within safe declarative schema."},{"role":"user","content":text}],
      "max_completion_tokens":2048,"stream":False,"store":False,"n":1}}
def consent(e,rows):
    body=e["body"];body["messages"][0]["content"]+=g.MEMORY_INSTRUCTION
    body["messages"].insert(-1,{"role":"user","content":g.MEMORY_HEADER+"\n".join(rows)})
    e["memory"]={"reviewId":1,"provider":"private-qa-live","model":"openai:"+e["model"],"chatId":"chat-2",
                "requestId":e["requestId"],"purpose":"answer current request with selected historical evidence","excerpts":rows}
    return e
class Cases(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory();self.addCleanup(self.tmp.cleanup)
        self.env={"ARCSEN_LIVE_ENABLED":"1","ARCSEN_BILLABLE_APPROVED":"1","ARCSEN_DISCOVERY_ENABLED":"1",
          "ARCSEN_GUARDIAN_CONSENT_CONFIRMED":"1","ARCSEN_UNDER18_SAFETY_REVIEW_APPROVED":"1","ARCSEN_RELAY_TOKEN":TOKEN,"ARCSEN_ALLOWED_SUBJECTS":SUBJECT,
          "OPENAI_API_KEY":"synthetic-not-a-provider-key","ARCSEN_BUDGET_DB":str(pathlib.Path(self.tmp.name)/"budget.sqlite"),
          "ARCSEN_MAX_PER_MINUTE":"3","ARCSEN_MAX_DAILY_REQUESTS":"20","ARCSEN_DAILY_RESERVED_TOKENS":"200000"}
        self.now=1800000000;self.fake=Fake();self.cfg=g.Config(self.env);self.g=g.Gateway(self.cfg,self.fake,lambda:self.now)
    def fault(self,code,fn):
        with self.assertRaises(g.Fault) as cm:fn()
        self.assertEqual(cm.exception.code,code)
    def test_default_and_each_approval_gate(self):
        cfg=g.Config({"ARCSEN_BUDGET_DB":self.env["ARCSEN_BUDGET_DB"]});g0=g.Gateway(cfg,self.fake)
        self.fault("LIVE_DISABLED",g0.catalog)
        self.fault("LIVE_DISABLED",lambda:g0.chat(SUBJECT,envelope()))
        for flag in ("ARCSEN_LIVE_ENABLED","ARCSEN_BILLABLE_APPROVED","ARCSEN_DISCOVERY_ENABLED","ARCSEN_GUARDIAN_CONSENT_CONFIRMED","ARCSEN_UNDER18_SAFETY_REVIEW_APPROVED"):
            env=dict(self.env);env[flag]="0";gg=g.Gateway(g.Config(env),self.fake)
            self.fault("LIVE_DISABLED",lambda:gg.chat(SUBJECT,envelope()))
        self.assertEqual(self.fake.discoveries,0);self.assertEqual(self.fake.calls,[])
    def test_auth_and_missing_identity(self):
        self.cfg.auth(TOKEN,SUBJECT)
        for t,s in [(None,SUBJECT),("wrong",SUBJECT),(TOKEN,"999"),(TOKEN,None)]:
            self.fault("DENIED",lambda:self.cfg.auth(t,s))
    def test_model_discovery_intersection_and_ttl_no_generation(self):
        self.fake.ids={"gpt-5.4-nano","unknown",g.MODERATION_MODEL}
        self.assertEqual([m["id"] for m in self.g.catalog()["models"]],[NANO])
        self.assertEqual(self.fake.discoveries,1);self.g.catalog();self.assertEqual(self.fake.discoveries,1)
        self.fault("MODEL_UNAVAILABLE",lambda:self.g.chat(SUBJECT,envelope()))
        self.now+=301;self.fake.ids=set();self.fault("MODEL_UNAVAILABLE",self.g.catalog)
        self.assertEqual(self.fake.calls,[])
    def test_unsupported_provider_and_arbitrary_model_rejected(self):
        for field,val in [("format","other"),("model","unapproved")]:
            e=envelope();e[field]=val
            self.fault("MODEL_UNAVAILABLE",lambda:self.g.chat(SUBJECT,e))
        self.assertEqual(self.fake.calls,[])
    def test_openai_chat_reconstructed_utf8_usage(self):
        o=self.g.chat(SUBJECT,envelope(text="ภาษาไทย"))
        self.assertEqual(o["response"]["choices"][0]["message"]["content"],"สวัสดี")
        self.assertEqual(o["usage"]["totalTokens"],54);self.assertEqual(o["usage"]["reasoningTokens"],3)
        _,b=self.fake.calls[0];self.assertFalse(b["store"]);self.assertFalse(b["stream"]);self.assertNotIn("n",b)
        self.assertEqual(b["reasoning_effort"],"none");self.assertIn(g.FIXED_POLICY,b["messages"][0]["content"])
        self.assertEqual(b["messages"][-1]["content"],"ภาษาไทย")
    def test_structured_schema_fixed_and_reasoning_validation(self):
        e=envelope();e["body"]["response_format"]={"type":"json_schema","json_schema":{"name":"arcsen_response_v1","strict":True,"schema":g.SCHEMA}}
        self.g.chat(SUBJECT,e);self.assertEqual(self.fake.calls[0][1]["response_format"],e["body"]["response_format"])
        e=envelope(2);e["body"]["reasoning_effort"]="high";self.g.chat(SUBJECT,e);self.assertEqual(self.fake.calls[1][1]["reasoning_effort"],"high")
        e=envelope(3);e["body"]["reasoning_effort"]="max";self.fault("UNSUPPORTED_REASONING",lambda:self.g.chat(SUBJECT,e))
        e=envelope(4);e["body"]["response_format"]={"type":"json_object"};self.fault("INVALID_REQUEST",lambda:self.g.chat(SUBJECT,e))
    def test_reject_tools_url_stream_and_overbudget(self):
        for key,value in [("tools",[{"type":"web_search"}]),("endpoint","https://example.invalid"),("stream",True),("max_completion_tokens",8192)]:
            e=envelope();e["body"][key]=value;self.fault("INVALID_REQUEST",lambda:self.g.chat(SUBJECT,e))
        e=envelope(text="x"*40000);self.fault("CONTEXT_TOO_LARGE",lambda:self.g.chat(SUBJECT,e))
        self.assertEqual(self.fake.calls,[])
    def test_credential_like_content_rejected_not_sent(self):
        value="api_key: "+"synthetic_"+("X"*24)
        self.fault("DENIED",lambda:self.g.chat(SUBJECT,envelope(text=value)))
        self.assertEqual(self.fake.calls,[])
    def test_memory_proof_exact_scope_no_implicit_approval(self):
        row="Exact historical excerpt: "+json.dumps({"text":"Synthetic solar garden"})
        e=consent(envelope(),[row]);self.g.chat(SUBJECT,e)
        self.assertEqual(self.fake.calls[0][1]["messages"][-2]["content"],g.MEMORY_HEADER+row)
        invalid=copy.deepcopy(e);invalid["requestId"]="request-2";invalid["memory"]["requestId"]="request-2";invalid["memory"]["excerpts"]=["Exact historical excerpt: unrelated"]
        self.fault("MEMORY_REVOKED",lambda:self.g.chat(SUBJECT,invalid))
        absent=copy.deepcopy(e);absent["requestId"]="request-3";del absent["memory"]
        self.fault("MEMORY_REVOKED",lambda:self.g.chat(SUBJECT,absent))
        self.g.chat(SUBJECT,envelope(4,text="Continue without memory"))
        self.assertNotIn(g.MEMORY_HEADER,str(self.fake.calls[1]))
    def test_rate_replay_and_persistent_budget(self):
        self.g.chat(SUBJECT,envelope());self.fault("DUPLICATE_REQUEST",lambda:self.g.chat(SUBJECT,envelope()))
        self.g.chat(SUBJECT,envelope(2));self.g.chat(SUBJECT,envelope(3))
        self.fault("RATE_LIMIT",lambda:self.g.chat(SUBJECT,envelope(4)))
        self.now+=61
        self.cfg.daily=3
        restarted=g.Gateway(self.cfg,self.fake,lambda:self.now)
        self.fault("COST_LIMIT",lambda:restarted.chat(SUBJECT,envelope(4)))
        with sqlite3.connect(self.cfg.db) as c:
            rows=c.execute("SELECT subject,reserve FROM requests").fetchall()
        self.assertEqual(len(rows),3);self.assertNotEqual(rows[0][0],SUBJECT);self.assertTrue(rows[0][1]>2048)
    def test_reserved_token_cap(self):
        self.cfg.reserved=4096
        self.fault("COST_LIMIT",lambda:self.g.chat(SUBJECT,envelope(text="x"*4000)))
        self.assertFalse(self.fake.calls)
    def test_concurrency_and_failed_request_consumes_reservation(self):
        self.cfg.concurrency=1; gg=g.Gateway(self.cfg,self.fake,lambda:self.now)
        self.assertTrue(gg.slots.acquire(False))
        self.fault("BUSY",lambda:gg.chat(SUBJECT,envelope()));gg.slots.release()
        self.fake.error=g.Fault("TIMEOUT",504);self.fault("TIMEOUT",lambda:gg.chat(SUBJECT,envelope()))
        self.fake.error=None;self.fault("DUPLICATE_REQUEST",lambda:gg.chat(SUBJECT,envelope()))
    def test_sanitized_errors_and_no_tool_response(self):
        self.assertEqual(g.map_http(429,{"error":{"code":"insufficient_quota"}}),"QUOTA")
        self.assertEqual(g.map_http(429),"RATE_LIMIT");self.assertEqual(g.map_http(503),"UNAVAILABLE");self.assertEqual(g.map_http(504),"TIMEOUT")
        p=g.PROFILES[MODEL]
        for response,code in [
            ({"choices":[{"finish_reason":"length"}]},"INCOMPLETE_RESPONSE"),
            ({"choices":[{"finish_reason":"content_filter"}]},"DENIED"),
            ({"choices":[{"finish_reason":"stop","message":{"role":"assistant","tool_calls":[]}}]},"INVALID_RESPONSE"),
            ({"choices":[{"finish_reason":"stop","message":{"role":"assistant","refusal":"no"}}]},"REFUSAL"),
            ({"choices":[{"finish_reason":"stop","message":{"role":"assistant","content":42}}]},"INVALID_RESPONSE")]:
            self.fault(code,lambda:g.clean_response(p,response,2))
        _,u=g.clean_response(p,completion(usage=False),100);self.assertEqual(u,{"latencyMs":100})
    def test_moderation_fail_closed_and_requires_discovered_moderation_model(self):
        self.fake.ids={"gpt-5.4-mini"}
        self.fault("MODEL_UNAVAILABLE",self.g.catalog)
        self.now+=301;self.fake.ids.add(g.MODERATION_MODEL)
        self.fake.block_moderation_at=1
        self.fault("DENIED",lambda:self.g.chat(SUBJECT,envelope()))
        self.assertFalse(self.fake.calls)
        self.fake.block_moderation_at=3
        self.fault("DENIED",lambda:self.g.chat(SUBJECT,envelope(2)))
        self.assertEqual(len(self.fake.calls),1);self.assertEqual(len(self.fake.moderations),3)
    def test_model_discovery_auth_metadata_only_mock(self):
        up=g.Upstream(self.cfg);calls=[]
        def call(provider,path,body=None):
            calls.append((provider,path,body));return {"data":[{"id":"gpt-5.4-mini"},{"id":"expired","shutdown_date":"2020-01-01"}]}
        up.call=call
        self.assertEqual(up.discover("openai"),{"gpt-5.4-mini"})
        self.assertEqual(calls,[("openai","/models",None)])
    def test_loopback_http_relay_auth_and_synthetic_response(self):
        server=g.ThreadingHTTPServer(("127.0.0.1",0),g.handler(self.g))
        worker=threading.Thread(target=server.serve_forever,daemon=True);worker.start()
        self.addCleanup(server.server_close);self.addCleanup(server.shutdown)
        origin="http://127.0.0.1:"+str(server.server_port)
        def request(path,token,subject,body=None):
            headers={"X-Arcsen-Relay-Token":token,"X-Arcsen-Subject":subject,"Content-Type":"application/json"}
            r=urllib.request.Request(origin+path,headers=headers,data=None if body is None else g.encode(body))
            try:
                with urllib.request.urlopen(r,timeout=3) as resp:return resp.status,json.load(resp)
            except urllib.error.HTTPError as e:return e.code,json.load(e)
        self.assertEqual(request("/v1/catalog","bad",SUBJECT)[0],403)
        self.assertEqual(request("/v1/catalog",TOKEN,SUBJECT)[0],200)
        status,answer=request("/v1/chat",TOKEN,SUBJECT,envelope(text="ทดสอบ"))
        self.assertEqual(status,200);self.assertEqual(answer["usage"]["totalTokens"],54)
        self.assertEqual(len(self.fake.calls),1)
    def test_strict_json_duplicate_fields_rejected(self):
        self.fault("INVALID_REQUEST",lambda:g.strict_json(b'{"x":1,"x":2}'))
        self.fault("INVALID_REQUEST",lambda:g.strict_json(b'{"x":NaN}'))
    def test_actual_luau_wire_evidence(self):
        path=pathlib.Path(__file__).resolve().parent.parent/"evidence"/"actual-luau-wires.jsonl"
        self.assertTrue(path.is_file())
        for i,line in enumerate(path.read_text().splitlines(),1):
            raw=json.loads(line);raw["session"]=f"00000000-0000-4000-8000-{i:012d}"
            profile,wire,res,key=g.validate_envelope(self.cfg,raw,{MODEL,NANO})
            self.assertTrue(res>self.cfg.output);self.assertEqual(profile["model"],raw["model"])
            self.assertFalse(wire["store"])
if __name__=="__main__":unittest.main(verbosity=2)
