"""Loopback-only bridge; browser writes require the exact extension Origin."""
import collections, json, pathlib, threading, time, hmac, os, sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlsplit

class Bridge:
    def __init__(self, root, ui_token=None):
        self.ui_token=ui_token
        self.root=pathlib.Path(root); self.eid=(self.root/'extension-id').read_text().strip()
        self.tabs=[]; self.last=0; self.cv=threading.Condition(); self.commands=collections.deque(maxlen=64)
    def queue(self, op, **args):
        with self.cv:
            self.commands.append((time.monotonic(),dict(op=op,**args))); self.cv.notify_all()
    def snapshot(self):
        with self.cv: return list(self.tabs), time.monotonic()-self.last<20
    def start(self):
        bridge=self
        class Handler(BaseHTTPRequestHandler):
            def log_message(self,*args): pass
            def reply(self,status,data=b'',mime='application/json'):
                self.send_response(status); self.send_header('Content-Type',mime); self.send_header('Content-Length',str(len(data))); self.send_header('Cache-Control','no-store'); self.end_headers(); self.wfile.write(data)
            def valid_host(self): return self.headers.get('Host')=='127.0.0.1:9999'
            def ui_authorized(self):
                return bool(bridge.ui_token) and hmac.compare_digest(self.headers.get("X-Vanta-UI", ""), bridge.ui_token)
            def do_GET(self):
                path=urlsplit(self.path).path
                if not self.valid_host(): return self.reply(403)
                if path=='/ui/state':
                    if not self.ui_authorized(): return self.reply(403)
                    tabs,online=bridge.snapshot()
                    return self.reply(200,json.dumps(dict(tabs=tabs,online=online)).encode())
                if path=='/health': return self.reply(200,b'{"ready":true}')
                for name,mime in [('update.xml','text/xml'),('extension.crx','application/x-chrome-extension')]:
                    if path==f'/ext/{bridge.eid}/{name}': return self.reply(200,(bridge.root/'ext'/bridge.eid/name).read_bytes(),mime)
                self.reply(404)
            def do_POST(self):
                if self.path=='/ui/command':
                    if not self.valid_host() or not self.ui_authorized(): return self.reply(403)
                    try:
                        n=int(self.headers.get('Content-Length','0'))
                        if not 0<n<=65536: return self.reply(413)
                        body=json.loads(self.rfile.read(n))
                        op=body.pop('op')
                        if op not in {'activate_tab','close_tab','create_tab','navigate_active','go_back','go_forward','reload','focus_or_open_pinned','focus_browser','new_pane','split_tab','merge_panes'}: return self.reply(400)
                        bridge.queue(op,**body)
                    except (ValueError,TypeError,KeyError,AttributeError): return self.reply(400)
                    return self.reply(200,b'{}')
                if not self.valid_host() or self.headers.get('Origin')!='chrome-extension://'+bridge.eid or self.headers.get('X-Vanta-Bridge')!=bridge.eid: return self.reply(403)
                try:
                    n=int(self.headers.get('Content-Length','0'))
                    if not 0<n<=2_000_000: return self.reply(413)
                    body=json.loads(self.rfile.read(n))
                except (ValueError,TypeError): return self.reply(400)
                if self.path=='/state' and isinstance(body,list):
                    tabs=[t for t in body if isinstance(t,dict) and isinstance(t.get('id'),int)]
                    with bridge.cv: bridge.tabs=tabs; bridge.last=time.monotonic()
                    return self.reply(200,b'{}')
                if self.path=='/poll':
                    with bridge.cv:
                        bridge.cv.wait_for(lambda:bool(bridge.commands),timeout=10)
                        cmds=[c for t,c in bridge.commands if time.monotonic()-t<15]; bridge.commands.clear()
                    return self.reply(200,json.dumps({'commands':cmds}).encode())
                self.reply(404)
        self.server=ThreadingHTTPServer(('127.0.0.1',9999),Handler)
        self.server.daemon_threads=True
        threading.Thread(target=self.server.serve_forever,daemon=True).start()

if __name__ == "__main__":
    bridge = Bridge(os.environ["VANTA_BRIDGE_ROOT"], os.environ["VANTA_UI_TOKEN"])
    bridge.start()
    threading.Event().wait()
