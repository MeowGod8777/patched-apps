"""Exercise real AOSP option parsing, not a sink accepting arbitrary pm arguments.

Vendor file is unmodified Apache-2.0 AOSP BasicShellCommandHandler.java.
Only Binder/Log are stubbed; installation and platform behavior are not emulated.
"""
from pathlib import Path
import hashlib
import json
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
vendor = ROOT / 'tests/vendor/BasicShellCommandHandler.java'
b = vendor.read_bytes()
assert hashlib.sha1(b'blob ' + str(len(b)).encode() + b'\0' + b).hexdigest() == '32e6f792ad886aa348d4902c5fd402b3580d0007'

with tempfile.TemporaryDirectory() as td:
    p = Path(td)
    (p / 'Binder.java').write_text('''package android.os;
public class Binder {
 public static int getCallingUid() { return 0; }
 public static int getCallingPid() { return 0; }
}''')
    (p / 'Log.java').write_text('''package android.util;
public class Log {
 public static int d(String t, String s) { return 0; }
 public static int d(String t, String s, Throwable x) { return 0; }
}''')
    (p / 'InstallArgs.java').write_text('''
import com.android.modules.utils.BasicShellCommandHandler;
import java.util.*;
public class InstallArgs extends BasicShellCommandHandler {
 public int onCommand(String c) { return 0; }
 public void onHelp() {}
 public static void main(String[] args) {
  if (args.length == 0 || !args[0].equals("install")) throw new IllegalArgumentException();
  InstallArgs p = new InstallArgs();
  p.init(null, null, null, null, args, 1);
  long size = -1;
  String opt;
  while ((opt = p.getNextOption()) != null) {
   switch (opt) {
    case "-r": break;
    case "--user":
     if (!p.getNextArgRequired().equals("0")) throw new IllegalArgumentException();
     break;
    case "-S": size = Long.parseLong(p.getNextArgRequired()); break;
    default: throw new IllegalArgumentException("Unknown option " + opt);
   }
  }
  ArrayList<String> remaining = new ArrayList<>();
  String s;
  while ((s = p.getNextArg()) != null) remaining.add(s);
  if (size <= 0 || !remaining.equals(List.of("-"))) throw new IllegalArgumentException("Not explicit stdin: " + remaining);
  System.out.println("STDIN_ARGUMENT_PASS");
 }
}''')
    compiled = subprocess.run(['java', '-m', 'jdk.compiler/com.sun.tools.javac.Main',
                              '-d', str(p), str(vendor), str(p/'Binder.java'),
                              str(p/'Log.java'), str(p/'InstallArgs.java')],
                             capture_output=True, text=True)
    assert compiled.returncode == 0, compiled.stderr
    for version, expected in [('0.2', False), ('0.3', True)]:
        source = (ROOT / f'IG_Piko_ResumeInstall_v{version}.sh').read_text()
        line = next(x for x in source.splitlines() if x.startswith('INSTALL_OUTPUT=$('))
        # Execute the script's actual command arguments with an argv emitter.
        emitter = p / 'args.py'
        emitter.write_text('import sys,json;print(json.dumps(sys.argv[1:]))')
        shell = 'APK=/dev/null; SIZE=123; INSTALL_STATUS=0\n' + line.replace('/system/bin/pm', f'python3 "{emitter}"') + '\nprintf "%s\\n" "$INSTALL_OUTPUT"\n'
        got = subprocess.run(['sh', '-c', shell], capture_output=True, text=True, check=True)
        args = json.loads(got.stdout)
        checked = subprocess.run(['java', '-cp', str(p), 'InstallArgs', *args],
                                 capture_output=True, text=True)
        assert (checked.returncode == 0) == expected, (version, args, checked.stderr)
        if not expected:
            assert 'Unknown option -' in checked.stderr
        print(f'PASS v{version}: ' + ('AOSP parser accepts explicit stdin' if expected else 'reproduces Unknown option -'))
    # The no-download repair offered to the user must reproduce v0.3 exactly.
    old = ROOT / 'IG_Piko_ResumeInstall_v0.2.sh'
    repaired = subprocess.run(['sed', 's/ - 2>/ -- - 2>/', str(old)], capture_output=True, check=True).stdout
    assert repaired == (ROOT/'IG_Piko_ResumeInstall_v0.3.sh').read_bytes()
    print('PASS on-device sed repair matches v0.3 byte for byte')
