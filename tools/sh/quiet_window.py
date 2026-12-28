#!/usr/bin/env python3
"""Windows: run Godot with a real window (the GPU needs one) that the owner never sees and that never takes the focus.

    python tools/sh/quiet_window.py "$GODOT" --path . --rendering-driver vulkan --audio-driver Dummy ...

Godot starts on a Windows desktop of its own (CreateDesktop), so its window can't appear over the owner's work. Hiding
the window after the fact is too late: Godot only answers once it has loaded (about 25 s). Add `--audio-driver Dummy`
yourself. TIMEOUT=<s> ends the run (exit 124); if this launcher is stopped, Godot goes too.
Used by render.sh, the film scripts and the trailer; use it for any window you open by hand.
"""
import ctypes
import os
import subprocess
import sys
from ctypes import wintypes as w

DESKTOP = "evoshard_tools"
GENERIC_ALL = 0x10000000
STARTF_USESTDHANDLES = 0x100
CREATE_SUSPENDED = 0x4
HANDLE_FLAG_INHERIT = 0x1
JOB_KILL_ON_CLOSE = 0x2000
WAIT_TIMEOUT = 0x102
INFINITE = 0xFFFFFFFF

user32 = ctypes.WinDLL("user32", use_last_error=True)
kernel32 = ctypes.WinDLL("kernel32", use_last_error=True)


class StartupInfo(ctypes.Structure):
    _fields_ = [("cb", w.DWORD), ("lpReserved", w.LPWSTR), ("lpDesktop", w.LPWSTR), ("lpTitle", w.LPWSTR),
                ("dwX", w.DWORD), ("dwY", w.DWORD), ("dwXSize", w.DWORD), ("dwYSize", w.DWORD), ("dwXCountChars", w.DWORD),
                ("dwYCountChars", w.DWORD), ("dwFillAttribute", w.DWORD), ("dwFlags", w.DWORD), ("wShowWindow", w.WORD),
                ("cbReserved2", w.WORD), ("lpReserved2", ctypes.c_void_p), ("hStdInput", w.HANDLE), ("hStdOutput", w.HANDLE),
                ("hStdError", w.HANDLE)]


class ProcessInfo(ctypes.Structure):
    _fields_ = [("hProcess", w.HANDLE), ("hThread", w.HANDLE), ("dwProcessId", w.DWORD), ("dwThreadId", w.DWORD)]


class BasicLimits(ctypes.Structure):
    _fields_ = [("PerProcessUserTimeLimit", ctypes.c_int64), ("PerJobUserTimeLimit", ctypes.c_int64), ("LimitFlags", w.DWORD),
                ("MinimumWorkingSetSize", ctypes.c_size_t), ("MaximumWorkingSetSize", ctypes.c_size_t), ("ActiveProcessLimit", w.DWORD),
                ("Affinity", ctypes.c_size_t), ("PriorityClass", w.DWORD), ("SchedulingClass", w.DWORD)]


class ExtendedLimits(ctypes.Structure):
    _fields_ = [("Basic", BasicLimits), ("IoInfo", ctypes.c_uint64 * 6), ("ProcessMemoryLimit", ctypes.c_size_t),
                ("JobMemoryLimit", ctypes.c_size_t), ("PeakProcessMemoryUsed", ctypes.c_size_t), ("PeakJobMemoryUsed", ctypes.c_size_t)]


user32.CreateDesktopW.restype = w.HANDLE
user32.CreateDesktopW.argtypes = [w.LPCWSTR, ctypes.c_void_p, ctypes.c_void_p, w.DWORD, w.DWORD, ctypes.c_void_p]
kernel32.GetStdHandle.restype = w.HANDLE
kernel32.GetStdHandle.argtypes = [w.DWORD]
kernel32.SetHandleInformation.argtypes = [w.HANDLE, w.DWORD, w.DWORD]
kernel32.CreateProcessW.argtypes = [w.LPCWSTR, w.LPWSTR, ctypes.c_void_p, ctypes.c_void_p, w.BOOL, w.DWORD, ctypes.c_void_p,
                                    w.LPCWSTR, ctypes.POINTER(StartupInfo), ctypes.POINTER(ProcessInfo)]
kernel32.CreateJobObjectW.restype = w.HANDLE
kernel32.CreateJobObjectW.argtypes = [ctypes.c_void_p, w.LPCWSTR]
kernel32.SetInformationJobObject.argtypes = [w.HANDLE, ctypes.c_int, ctypes.c_void_p, w.DWORD]
kernel32.AssignProcessToJobObject.argtypes = [w.HANDLE, w.HANDLE]
kernel32.ResumeThread.argtypes = [w.HANDLE]
kernel32.WaitForSingleObject.argtypes = [w.HANDLE, w.DWORD]
kernel32.GetExitCodeProcess.argtypes = [w.HANDLE, ctypes.POINTER(w.DWORD)]
kernel32.TerminateProcess.argtypes = [w.HANDLE, w.UINT]


def need(ok, what):
    if not ok:
        sys.exit("quiet_window.py: %s failed: %s" % (what, ctypes.WinError(ctypes.get_last_error())))
    return ok


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    limit = float(os.environ.get("TIMEOUT") or 0)
    desktop = need(user32.CreateDesktopW(DESKTOP, None, None, 0, GENERIC_ALL, None), "CreateDesktop")   # opens it if it exists
    si = StartupInfo()
    si.cb = ctypes.sizeof(si)
    si.lpDesktop = DESKTOP
    si.dwFlags = STARTF_USESTDHANDLES
    si.hStdInput, si.hStdOutput, si.hStdError = [kernel32.GetStdHandle(n & 0xFFFFFFFF) for n in (-10, -11, -12)]
    for h in (si.hStdInput, si.hStdOutput, si.hStdError):
        if h:
            kernel32.SetHandleInformation(h, HANDLE_FLAG_INHERIT, HANDLE_FLAG_INHERIT)
    # Godot ends when this process does, however that happens: the job closes with our last handle to it.
    job = need(kernel32.CreateJobObjectW(None, None), "CreateJobObject")
    limits = ExtendedLimits()
    limits.Basic.LimitFlags = JOB_KILL_ON_CLOSE
    need(kernel32.SetInformationJobObject(job, 9, ctypes.byref(limits), ctypes.sizeof(limits)), "SetInformationJobObject")
    pi = ProcessInfo()
    line = ctypes.create_unicode_buffer(subprocess.list2cmdline(sys.argv[1:]))
    need(kernel32.CreateProcessW(None, line, None, None, True, CREATE_SUSPENDED, None, None, ctypes.byref(si), ctypes.byref(pi)),
         "starting %s" % sys.argv[1])
    kernel32.AssignProcessToJobObject(job, pi.hProcess)
    kernel32.ResumeThread(pi.hThread)
    waited = 0.0
    while kernel32.WaitForSingleObject(pi.hProcess, 250) == WAIT_TIMEOUT:   # short waits, so Ctrl+C gets through
        waited += 0.25
        if limit and waited > limit:
            kernel32.TerminateProcess(pi.hProcess, 124)
            kernel32.WaitForSingleObject(pi.hProcess, INFINITE)
            return 124
    code = w.DWORD()
    kernel32.GetExitCodeProcess(pi.hProcess, ctypes.byref(code))
    del desktop, job
    return code.value & 0xFF


if __name__ == "__main__":
    sys.exit(main())
