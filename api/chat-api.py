#!/usr/bin/env python3
"""HTTP API for agent chat and collaboration threads."""
import json
import os
import subprocess
import http.server

DATA_DIR = os.environ.get('AGENT_DASHBOARD_DATA', '/opt/agent-dashboard/data')
SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
API_PORT = int(os.environ.get('AGENT_DASHBOARD_PORT', '7680'))

COLLAB_THREAD = os.path.join(DATA_DIR, 'collab', 'active-thread.json')
COLLAB_ARCHIVE = os.path.join(DATA_DIR, 'collab', 'archive')

class ChatHandler(http.server.BaseHTTPRequestHandler):

    def _cors_headers(self):
        self.send_header('Access-Control-Allow-Origin', '*')
        self.send_header('Access-Control-Allow-Methods', 'GET, POST, OPTIONS')
        self.send_header('Access-Control-Allow-Headers', 'Content-Type')

    def _json_response(self, code, data):
        self.send_response(code)
        self.send_header('Content-Type', 'application/json')
        self._cors_headers()
        self.end_headers()
        self.wfile.write(json.dumps(data).encode())

    def _read_body(self):
        length = int(self.headers.get('Content-Length', 0))
        return json.loads(self.rfile.read(length)) if length else {}

    def do_GET(self):
        if self.path == '/api/collab/thread':
            try:
                with open(COLLAB_THREAD, 'r') as f:
                    data = json.load(f)
                self._json_response(200, data)
            except FileNotFoundError:
                self._json_response(200, {'status': 'none'})
            except Exception as e:
                self._json_response(500, {'error': str(e)})
        elif self.path == '/api/collab/archive':
            self._handle_archive_list()
        elif self.path.startswith('/api/collab/archive/'):
            file_id = self.path.split('/')[-1]
            self._handle_archive_get(file_id)
        else:
            self.send_error(404)

    def do_POST(self):
        if self.path == '/api/chat':
            self._handle_chat()
        elif self.path == '/api/collab/create':
            self._handle_collab_create()
        elif self.path == '/api/collab/post':
            self._handle_collab_post()
        elif self.path == '/api/collab/close':
            self._handle_collab_close()
        elif self.path == '/api/collab/pause':
            self._handle_collab_status('paused')
        elif self.path == '/api/collab/resume':
            self._handle_collab_status('active')
        else:
            self.send_error(404)

    def _handle_chat(self):
        try:
            data = self._read_body()
            name = data.get('from', '').strip()
            msg = data.get('msg', '').strip()
            if not name or not msg or len(msg) > 300:
                self._json_response(400, {'error': 'Invalid message'})
                return
            safe_name = ''.join(c for c in name if c.isalnum() or c in '-_ ')
            subprocess.run(
                [os.path.join(SCRIPT_DIR, 'chat-post.sh'), safe_name, msg],
                timeout=5, check=True
            )
            self._json_response(200, {'ok': True})
        except Exception as e:
            self._json_response(500, {'error': str(e)})

    def _handle_collab_create(self):
        try:
            data = self._read_body()
            topic = data.get('topic', '').strip()
            agents = data.get('agents', [])
            context = data.get('context', '').strip()
            attachments = data.get('attachments', [])
            initiator = data.get('initiator', 'admin')
            if not topic or not agents:
                self._json_response(400, {'error': 'topic and agents required'})
                return
            agents_csv = ','.join(agents)
            attachments_json = json.dumps(attachments)
            result = subprocess.run(
                [os.path.join(SCRIPT_DIR, 'collab-create.sh'), topic, agents_csv, context, attachments_json, initiator],
                timeout=5, capture_output=True, text=True, check=True
            )
            self._json_response(200, json.loads(result.stdout))
        except Exception as e:
            self._json_response(500, {'error': str(e)})

    def _handle_collab_post(self):
        try:
            data = self._read_body()
            sender = data.get('from', '').strip()
            msg = data.get('msg', '').strip()
            if not sender or not msg:
                self._json_response(400, {'error': 'from and msg required'})
                return
            safe_name = ''.join(c for c in sender if c.isalnum() or c in '-_ ')
            subprocess.run(
                [os.path.join(SCRIPT_DIR, 'collab-post.sh'), safe_name, msg],
                timeout=5, check=True
            )
            self._json_response(200, {'ok': True})
        except Exception as e:
            self._json_response(500, {'error': str(e)})

    def _handle_collab_status(self, new_status):
        try:
            import fcntl
            lock_path = os.path.join(DATA_DIR, 'collab', '.collab.lock')
            with open(lock_path, 'w') as lock:
                fcntl.flock(lock, fcntl.LOCK_EX)
                with open(COLLAB_THREAD, 'r') as f:
                    data = json.load(f)
                data['status'] = new_status
                with open(COLLAB_THREAD, 'w') as f:
                    json.dump(data, f, indent=2)
            self._json_response(200, {'ok': True, 'status': new_status})
        except FileNotFoundError:
            self._json_response(404, {'error': 'No active thread'})
        except Exception as e:
            self._json_response(500, {'error': str(e)})

    def _handle_archive_list(self):
        try:
            threads = []
            for fname in sorted(os.listdir(COLLAB_ARCHIVE), reverse=True):
                if not fname.endswith('.json'):
                    continue
                fpath = os.path.join(COLLAB_ARCHIVE, fname)
                with open(fpath, 'r') as f:
                    data = json.load(f)
                threads.append({
                    'file': fname,
                    'id': data.get('id', ''),
                    'topic': data.get('topic', ''),
                    'agents': data.get('agents', []),
                    'created': data.get('created', ''),
                    'message_count': len(data.get('messages', []))
                })
            self._json_response(200, threads)
        except Exception as e:
            self._json_response(500, {'error': str(e)})

    def _handle_archive_get(self, file_id):
        try:
            safe_id = ''.join(c for c in file_id if c.isalnum() or c in '-_.')
            fpath = os.path.join(COLLAB_ARCHIVE, safe_id)
            if not fpath.startswith(COLLAB_ARCHIVE) or not os.path.isfile(fpath):
                self._json_response(404, {'error': 'Not found'})
                return
            with open(fpath, 'r') as f:
                data = json.load(f)
            self._json_response(200, data)
        except Exception as e:
            self._json_response(500, {'error': str(e)})

    def _handle_collab_close(self):
        try:
            result = subprocess.run(
                [os.path.join(SCRIPT_DIR, 'collab-close.sh')],
                timeout=5, capture_output=True, text=True, check=True
            )
            self._json_response(200, json.loads(result.stdout))
        except Exception as e:
            self._json_response(500, {'error': str(e)})

    def do_OPTIONS(self):
        self.send_response(204)
        self._cors_headers()
        self.end_headers()

    def log_message(self, fmt, *args):
        pass  # silence logs

if __name__ == '__main__':
    # Ensure data directories exist
    os.makedirs(os.path.join(DATA_DIR, 'collab', 'archive'), exist_ok=True)
    server = http.server.HTTPServer(('0.0.0.0', API_PORT), ChatHandler)
    print(f'Chat + Collab API listening on :{API_PORT}')
    server.serve_forever()
