# AWS Graviton cpuidle driver

A cpuidle driver for AWS Graviton SOCs which adds a brief polling idle
state before falling back to the default wfi (wait for interrupt) idle
routine, to improve performance of latency sensitive workloads.

Two idle states are registered, chosen by the default cpuidle governor.

| State | Behavior |
| --- | --- |
| `gv_poll` | Polls task state for resched in wfe loop up to `poll_limit_us` (1ms by default). |
| `gv_default` | Falls through to `arch_cpu_idle()`, i.e. wfi |

## Module parameters

| Parameter | Default | Description |
| --- | --- | --- |
| `poll_limit_us` | `1000` | How long `gv_poll` polls, in microseconds, before the CPU goes idle. Also sets the target residency of `gv_default`. Valid range is `1` to `100000`; other values are rejected with `-EINVAL`. Read-only after load. |

Set it when loading the module:

```sh
sudo modprobe cpuidle-graviton poll_limit_us=500
```

or at boot, with a line in `/etc/modprobe.d/cpuidle-graviton.conf`:

```
options cpuidle-graviton poll_limit_us=500
```

The value in use is in `/sys/module/cpuidle_graviton/parameters/poll_limit_us`.

## Requirements

The driver only registers on AWS Nitro Graviton instances, otherwise
returns `-ENODEV`.

It also needs the following from the kernel to build and link:

- `TIF_POLLING_NRFLAG` and `TIF_NEED_RESCHED` must be defined in arm64
  thread_info.h for the polling mechanism in `gv_poll` state to work.
- `arch_cpu_idle()` must be exported to modules for the `gv_default`
  state to call.
- `CONFIG_ACPI` must be enabled in `.config` for platform detection.
- `CONFIG_KUNIT` must be enabled in `.config` for unit tests.

## Build

Build `cpuidle-graviton.ko` for the running kernel:

```sh
make
```

(Alternative) Build for a different kernel:

```sh
make KVER=7.3.1-xxx-gvidle-al2027+
make KDIR=~/linux
```

## Install

Install into `/lib/modules/$(uname -r)` and run `depmod`.

```sh
sudo make modules_install
```

Install `/etc/modules-load.d/cpuidle-graviton.conf` to load on boot.

```sh
sudo make config_install
```

## Manual Load

Load from installed modules directory:

```sh
sudo modprobe cpuidle-graviton
```

(Alternative) Load a local build for testing purposes:

```sh
sudo rmmod cpuidle-graviton
sudo insmod cpuidle-graviton.ko
```

On success it logs one line in `dmesg` and takes over as the active driver:

```
cpuidle_graviton: registered on AWSNITRO system, poll_limit_us=1000
```

Confirm it is in use, and watch the states being entered:

```sh
cat /sys/devices/system/cpu/cpuidle/current_driver
grep . /sys/devices/system/cpu/cpu0/cpuidle/state*/{name,usage}
```

## Unit Test

Build `cpuidle-graviton-kunit.ko`:

```sh
make kunit
```

Run tests and report results:

```sh
sudo make kunit_run
```
