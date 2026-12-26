# Scripts/test-native-companion.py
"""Drive the production bridge with bundled weights while denying network syscalls."""
import ctypes as c
import errno
import os
import resource
import socket
import sys
import time

started = time.monotonic()
seccomp = c.CDLL("libseccomp.so.2")
seccomp.seccomp_init.argtypes = [c.c_uint32]
seccomp.seccomp_init.restype = c.c_void_p
seccomp.seccomp_rule_add.argtypes = [c.c_void_p, c.c_uint32, c.c_int, c.c_uint]
seccomp.seccomp_syscall_resolve_name.argtypes = [c.c_char_p]
seccomp.seccomp_load.argtypes = [c.c_void_p]
seccomp.seccomp_release.argtypes = [c.c_void_p]
context = seccomp.seccomp_init(0x7FFF0000)  # SCMP_ACT_ALLOW
assert context
for name in (b"socket", b"socketpair", b"connect"):
    number = seccomp.seccomp_syscall_resolve_name(name)
    assert number >= 0 and seccomp.seccomp_rule_add(context, 0x00050000 | errno.EPERM, number, 0) == 0
assert seccomp.seccomp_load(context) == 0
seccomp.seccomp_release(context)
try:
    socket.socket(socket.AF_INET, socket.SOCK_STREAM)
except PermissionError:
    pass
else:
    raise RuntimeError("Socket sandbox did not take effect")

bridge = c.CDLL(os.environ["DEEN_TEST_NATIVE_BRIDGE"])
pointer = c.c_void_p
for name, arguments, result in [
    ("db_cancellation_create", [], pointer),
    ("db_cancellation_signal", [pointer], None),
    ("db_cancellation_destroy", [pointer], None),
    ("db_model_open", [c.c_char_p], pointer),
    ("db_model_close", [pointer], None),
    ("db_model_reset", [pointer], None),
    ("db_model_begin", [pointer, c.c_char_p, pointer], c.c_int32),
    ("db_model_next", [pointer, pointer, c.c_int32], c.c_int32),
]:
    function = getattr(bridge, name)
    function.argtypes = arguments
    function.restype = result

path = os.fsencode(os.environ["DEEN_TEST_MODEL"])
assert not bridge.db_model_open(path + b".missing"), "Unexpected model initialization"
model = bridge.db_model_open(path)
assert model, "Unable to open the bundled weights"
prompts = sys.stdin.buffer.read().split(b"\x1e")
try:
    cancelled = bridge.db_cancellation_create()
    assert cancelled
    try:
        assert bridge.db_model_begin(model, prompts[0], cancelled) == 0
        bridge.db_cancellation_signal(cancelled)
        assert bridge.db_model_next(model, c.create_string_buffer(512), 512) == -1
    finally:
        bridge.db_model_reset(model)
        bridge.db_cancellation_destroy(cancelled)

    answers = []
    for prompt in prompts:
        cancellation = bridge.db_cancellation_create()
        assert cancellation
        try:
            assert bridge.db_model_begin(model, prompt, cancellation) == 0
            output = bytearray()
            for _ in range(145):
                chunk = c.create_string_buffer(512)
                size = bridge.db_model_next(model, chunk, 512)
                if size == -1:
                    break
                assert size >= 0
                output.extend(chunk.raw[:size])
            else:
                raise RuntimeError("Response exceeded the native token cap")
            assert len(output) > 12, "Model failed to generate a substantive response"
            answers.append(output.decode("utf-8"))
        finally:
            bridge.db_model_reset(model)
            bridge.db_cancellation_destroy(cancellation)
    print("\x1e".join(answers))
finally:
    bridge.db_model_close(model)

print(f"Linux native offline run: {time.monotonic() - started:.1f} s, peak RSS {resource.getrusage(resource.RUSAGE_SELF).ru_maxrss} KiB", file=sys.stderr)
