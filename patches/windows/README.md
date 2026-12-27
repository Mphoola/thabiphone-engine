The pinned AOSP engine uses Google `clang-r487747c` (Clang 17.0.2).
Recent Windows runners select MSVC 14.44 headers, which require Clang 19.
`scripts/setup-windows.ps1` installs MSVC 14.34 / Visual Studio 17.4 side by side.

The accompanying QEMU patch passes `EMULATOR_MSVC_TOOLSET` to the upstream
`vcvars64.bat` invocation and rejects a different effective toolset. This is
necessary because upstream recreates the environment after the Actions setup
step. It does not disable Microsoft's STL compiler checks or change ABI macros.

The patch applies to QEMU commit `9f0811e72acfc46edc39d3d0baedd796f7d03309`.
Its mixed line endings preserve the upstream Python file's CRLF source bytes.
Keep it in the corresponding-source archive and record its digest in build
provenance.

Primary references:
- [Microsoft component catalog](https://learn.microsoft.com/en-us/visualstudio/install/workload-component-id-vs-enterprise?view=visualstudio)
- [Selecting an MSVC toolset with vcvars](https://learn.microsoft.com/en-us/cpp/build/building-on-the-command-line?view=msvc-170)
- [Visual Studio installer command-line parameters](https://learn.microsoft.com/en-us/visualstudio/install/use-command-line-parameters-to-install-visual-studio?view=visualstudio)

`0003-keep-xsave-on-windows-server-2022.patch`: QEMU switches XSAVE off for
Windows versions before 11. Windows Server 2022 refuses such a virtual machine
on AMD processors (`WHvSetupPartition` answers `c0350005`, seen on EPYC 7763
and 9V45; Intel accepts it), and accepts it with XSAVE left as it is. The patch
treats build 20348 like Windows 11. Windows 10 is unchanged.

`0004-keep-the-processors-clock-steady.patch`: the emulator writes the time
stamp counter (TSC) back with every other register while Android runs, so the
virtual processors disagree about it. Linux then switches from the TSC to the
HPET ("TSC synchronization: Measured 34351501433 cycles TSC warp between CPUs"),
and each reading of the time leaves the virtual machine. One reading took about
0.6 ms on a Core i5-2400. Upstream QEMU sets the TSC only after a reset and after
loading a state, with the partition's time suspended ("WHPX: TSC get and set
should be dependent on VM state"). The patch does the same.

`0005-let-angle-draw-on-windows.patch`: `-gpu angle_indirect` draws with Direct3D
11 through ANGLE. Google turns it into SwiftShader, which draws with the
processor, since its issue 328275986. The other modes are unchanged. Android 14
does not start on a graphics chip that has only OpenGL 3.1 (Intel HD Graphics
2000): its SurfaceFlinger ends with signal 6 again and again.

`0006-save-an-interrupt-that-is-on-its-way.patch`: an interrupt that the emulator
has handed to a virtual processor, but that Android has not taken yet, was
missing in a saved state. The APIC counts it as being handled, so after loading
it held back this and all lower interrupts of that processor, its timer among
them. Android's kernel then reports "rcu_preempt kthread timer wakeup didn't
happen" and "Possible timer handling issue on cpu=0", adb can stay offline, and
Android does not shut down. ThabiPhone saw it in 3 of 36 continued starts, with
and without patch 0004. The patch keeps the interrupt in the fields that a state
has for KVM. Proof, with busy timers on both processors: 118 of 194 continued
starts froze without the patch, 0 of 700 with it (27 December 2026).
