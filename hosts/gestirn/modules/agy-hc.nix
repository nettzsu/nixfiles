{ lib, pkgs, ... }:

let
  bridge = pkgs.writeText "agy-hc.py" ''
    import fcntl, json, os, re, secrets, socket, subprocess, sys
    from pathlib import Path

    hc = '${pkgs.herdr-core}/bin/hc'
    program = ['/run/current-system/sw/bin/agy', '--sandbox']
    runtime = Path('/run/user/1000')
    endpoint = '/run/agy-hc.sock'
    label = 'owner=agy-hc'

    def call(*args):
        p = subprocess.run([hc, *args], capture_output=True, text=True, timeout=70)
        if p.returncode:
            raise ValueError('hc ' + args[0] + ' failed; check status before retrying')
        return p.stdout

    def valid(name):
        if not re.fullmatch(r'agy-[0-9a-f]{12}', name):
            raise ValueError('expected an agy-hc name')
        return runtime / (name + '.manual')

    def lookup(name):
        marker = valid(name)
        info = json.loads(call('get', '--json', name))
        if (info.get('name') != name or info.get('argv') != program or
                info.get('labels', {}).get('owner') != 'agy-hc' or info.get('keep')):
            raise ValueError('not a managed terminal')
        return info, marker

    def manage(args):
        if args == ['start']:
            name = 'agy-' + secrets.token_hex(6)
            call('run', '--bg', '--no-parent', '--no-notify', '--name', name,
                 '--label', label, '--cwd', '/home/nettzsu/wired', '--', *program)
            return name
        if args == ['ls']:
            rows = json.loads(call('ls', '--json', '--label', label))['terminals']
            return '\n'.join(r['name'] for r in rows if re.fullmatch(
                r'agy-[0-9a-f]{12}', r.get('name') or "") and '/' not in r['address'])
        if len(args) < 2:
            raise ValueError('start | ls | status/read/send/stop NAME')
        op, name, *rest = args
        info, marker = lookup(name)
        if op == 'status' and not rest:
            return json.dumps(dict(state=info['state'], status=None if marker.exists() else info.get('status'),
                                   manual=marker.exists(), turn=info.get('turn')))
        if marker.exists():
            raise ValueError('manual control; owner must release first')
        if op == 'read' and not rest:
            return call('read', '--lines', '40', name)
        if op == 'stop' and not rest:
            if info['state'] == 'live':
                call('kill', name)
            return call('rm', name)
        if op == 'send' and len(rest) == 1:
            text = rest[0].strip()
            if not text or text.startswith(('!', '/')) or not text.isprintable():
                raise ValueError('one plain-text prompt required')
            if (info.get('status') or {}).get('app') != 'antigravity':
                raise ValueError('agent not ready')
            state = info['status'].get('state')
            if state not in ('idle', 'done'):
                raise ValueError('agent busy or waiting for owner')
            guard = ['--if', 'idle'] if state == 'idle' else []
            return call('send', *guard, '--', name, text)
        raise ValueError('unsupported request')

    def main(args):
        if args == ['--serve']:
            data = sys.stdin.buffer.readline(16385)
            if len(data) > 16384 or not data.endswith(b'\n'):
                raise ValueError('invalid request size')
            request = json.loads(data)
            if not isinstance(request, list) or not all(isinstance(s, str) for s in request):
                raise ValueError('expected strings')
            with (runtime / 'agy-hc.lock').open('a') as lock:
                fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
                print(json.dumps({'result': manage(request)}))
        elif args == ['ls'] and os.getuid() == 1000:
            print(manage(args))
        elif len(args) == 2 and args[0] in ('take', 'release'):
            if os.getuid() != 1000:
                raise ValueError('owner only')
            with (runtime / 'agy-hc.lock').open('a') as lock:
                fcntl.flock(lock, fcntl.LOCK_EX)
                info, marker = lookup(args[1])
                if args[0] == 'release':
                    marker.unlink(missing_ok=True)
                    return
                marker.touch()
            os.execv(hc, [hc, 'attach', args[1]])
        else:
            with socket.socket(socket.AF_UNIX) as s:
                s.settimeout(85)
                s.connect(endpoint)
                s.sendall(json.dumps(args, ensure_ascii=False).encode() + b'\n')
                reply = json.loads(s.makefile('rb').readline())
                if 'error' in reply:
                    sys.exit(reply['error'])
                print(reply['result'])

    try:
        main(sys.argv[1:])
    except (ValueError, OSError, subprocess.TimeoutExpired) as e:
        if sys.argv[1:] == ['--serve']:
            print(json.dumps({'error': str(e)}))
        else:
            sys.exit(str(e))
  '';
  cmd = "${pkgs.python3}/bin/python3 -I ${bridge}";
in
{
  environment.systemPackages = [ (pkgs.writeShellScriptBin "agy-hc" ''
    exec ${cmd} "$@"
  '') ];
  systemd.sockets.agy-hc = {
    wantedBy = [ "sockets.target" ];
    socketConfig = {
      ListenStream = "/run/agy-hc.sock";
      SocketGroup = "hermes";
      SocketMode = "0660";
      Accept = true;
      MaxConnections = 4;
      RemoveOnStop = true;
    };
  };
  systemd.services."agy-hc@" = {
    after = [ "user@1000.service" ];
    requires = [ "user@1000.service" ];
    environment = {
      HOME = "/home/nettzsu";
      XDG_RUNTIME_DIR = "/run/user/1000";
      DBUS_SESSION_BUS_ADDRESS = "unix:path=/run/user/1000/bus";
      PATH = lib.mkForce "/run/current-system/sw/bin:/bin";
    };
    serviceConfig = {
      User = "nettzsu";
      ExecStart = "${cmd} --serve";
      StandardInput = "socket";
      StandardOutput = "socket";
      StandardError = "journal";
      RuntimeMaxSec = 80;
      NoNewPrivileges = true;
      UMask = "0077";
    };
  };
}
