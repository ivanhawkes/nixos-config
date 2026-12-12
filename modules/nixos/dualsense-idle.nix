# Switch a PS5 DualSense off after a spell without input, to save its battery.
#
# BlueZ's own IdleTimeout cannot do it: the pad streams reports even when nobody
# touches it, and each one restarts that timer.
{ pkgs, ... }:
let
  idleSeconds = 15 * 60;

  # shortcut: the touchpad and motion sensors are separate devices and do not
  # count as input, watch them too if a game is played with those alone.
  dualsense-idle = pkgs.writers.writePython3 "dualsense-idle" { } ''
    import os
    import select
    import struct
    import subprocess
    import sys
    import time

    EVENT = struct.Struct("llHHi")  # struct input_event
    EV_KEY, EV_ABS = 1, 3
    ABS_HAT0X, ABS_HAT0Y = 16, 17
    JITTER = 8  # of 255: an untouched stick wavers by 1


    def is_input(kind, code, value, rest):
        if kind == EV_KEY:
            return True
        if kind != EV_ABS:
            return False
        if code in (ABS_HAT0X, ABS_HAT0Y):  # the D-pad, only ever -1, 0 or 1
            return True
        if abs(value - rest.setdefault(code, value)) <= JITTER:
            return False
        rest[code] = value
        return True


    assert is_input(EV_ABS, ABS_HAT0X, 1, {})
    assert not is_input(EV_ABS, 0, 129, {0: 128})
    assert is_input(EV_ABS, 0, 160, {0: 128})

    node, seconds = sys.argv[1], float(sys.argv[2])
    with open(f"/sys/class/input/{os.path.basename(node)}/device/uniq") as f:
        address = f.read().strip()

    rest = {}
    deadline = time.monotonic() + seconds
    try:
        with open(node, "rb", buffering=0) as pad:
            while select.select(
                [pad], [], [], max(0, deadline - time.monotonic())
            )[0]:
                for _, _, *event in EVENT.iter_unpack(pad.read(EVENT.size * 64)):
                    if is_input(*event, rest):
                        deadline = time.monotonic() + seconds
    except OSError:
        sys.exit()  # already switched off or out of range

    print(f"No input for {seconds:.0f} s, switching off {address}")
    subprocess.run(
        ["bluetoothctl", "disconnect", address],
        check=True,
        timeout=30,
    )
  '';
in
{
  # Bluetooth (bus 0005) only: over USB the pad is charging.
  services.udev.extraRules = ''
    ACTION!="remove", SUBSYSTEM=="input", KERNEL=="event*", ENV{ID_INPUT_JOYSTICK}=="1", ATTRS{id/bustype}=="0005", ATTRS{id/vendor}=="054c", ATTRS{id/product}=="0ce6", TAG+="systemd", ENV{SYSTEMD_WANTS}+="dualsense-idle@%k.service"
  '';

  systemd.services."dualsense-idle@" = {
    description = "Switch off an idle DualSense controller (%I)";
    path = [ pkgs.bluez ];
    serviceConfig = {
      ExecStart = "${dualsense-idle} /dev/input/%I ${toString idleSeconds}";
      DynamicUser = true;
      SupplementaryGroups = [ "input" ];
    };
  };
}
