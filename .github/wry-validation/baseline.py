from pathlib import Path
import subprocess

base = '53a5ad8d4a242408475c5f548688f9ed600c42ab'
marker = '\n#[cfg(test)]\nmod tests {'
for name in ['main_pipe', 'mod']:
    path = Path(f'src/android/{name}.rs')
    test = marker + path.read_text().rsplit(marker, 1)[1]
    original = subprocess.check_output(['git', 'show', f'{base}:{path}'], text=True)
    if name == 'main_pipe':
        test = test.replace('  use super::*;', '  use super::*;\n  use std::io;', 1)
    if name == 'mod':
        # Same lock-held invocation as the existing JNI entry point, factored into
        # a helper solely to call it without a Java VM in the native regression.
        original += '''\nfn dispatch_ipc(webview_id: &str, request: Request<String>) {
  if let Some(ipc) = IPC.lock().unwrap().get(webview_id) {
    (ipc.handler)(request);
  }
}\n'''
        test = test.replace('Arc::new(UnsafeIpc {\n        handler: Box::new(move |_| {', 'UnsafeIpc::new(Box::new(move |_| {').replace('        }),\n      }),', '      })),')
    path.write_text(original + test)
# Preserve the original JNI binding and its behavior, not the patched wakeup.
path = Path('src/android/binding.rs')
path.write_bytes(subprocess.check_output(['git', 'show', f'{base}:{path}']))
