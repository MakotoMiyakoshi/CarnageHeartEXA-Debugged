"""Validate and measure the first projectile record in four local EXA trials."""
from argparse import ArgumentParser
from dataclasses import dataclass
import json
from math import acos, atan2, degrees, dist, hypot, isfinite
from pathlib import Path
import re
from struct import unpack_from

BIRTH_AXIS = 0x094ECF40
POSITION = 0x094ECF50
FLIGHT_AXIS = 0x094ECF80
VELOCITY = 0x094ECFA0
MOUNT_AXIS = 0x09669B90
FULL_RAM_BASE = 0x08800000
PROJECTILE_REGION_BASE = 0x094E0000
MOUNT_REGION_BASE = 0x09669B00


@dataclass(frozen=True)
class Sample:
    frame: int
    birth_axis: tuple
    position: tuple
    flight_axis: tuple
    velocity: tuple
    mount_axis: tuple


def vec(data, address, base):
    return unpack_from("<3f", data, address - base)


def read_samples(captures, trial):
    pattern = re.compile(rf"{re.escape(trial)}-ram-(\d+)\.bin")
    for path in sorted(captures.glob(f"{trial}-ram-*.bin"),
                       key=lambda item: int(pattern.fullmatch(item.name)[1])):
        frame = int(pattern.fullmatch(path.name)[1])
        data = path.read_bytes()
        if len(data) == 0x01800000:
            base, mount, mount_base = FULL_RAM_BASE, data, FULL_RAM_BASE
        elif len(data) == 0x20000:
            base = PROJECTILE_REGION_BASE
            mount = (captures / f"{trial}-mount-{frame}.bin").read_bytes()
            if len(mount) != 0x200:
                raise ValueError(f"{trial}: unexpected mount capture size")
            mount_base = MOUNT_REGION_BASE
        else:
            raise ValueError(f"{trial}: unexpected memory capture size")
        yield Sample(frame, vec(data, BIRTH_AXIS, base), vec(data, POSITION, base),
                     vec(data, FLIGHT_AXIS, base), vec(data, VELOCITY, base),
                     vec(mount, MOUNT_AXIS, mount_base))


def elevation(vector):
    x, y, z = vector
    return degrees(atan2(y, hypot(x, z)))


def separation(a, b):
    cosine = sum(x*y for x, y in zip(a, b)) / (hypot(*a) * hypot(*b))
    return degrees(acos(max(-1.0, min(1.0, cosine))))


def valid_projectile(sample):
    return (all(isfinite(value) for vector in
                (sample.birth_axis, sample.position, sample.flight_axis, sample.velocity)
                for value in vector)
            and abs(hypot(*sample.birth_axis) - 1.0) < 0.002
            and abs(hypot(*sample.flight_axis) - 1.0) < 0.002
            and 150 < hypot(*sample.velocity) < 650
            and 0 < sample.position[1] < 150)


def measure(captures, trial, weapon, command):
    samples = list(read_samples(captures, trial))
    index = next(i for i, sample in enumerate(samples) if valid_projectile(sample))
    if not index or samples[index].frame != samples[index-1].frame + 1:
        raise ValueError(f"{trial}: capture does not bracket projectile birth")
    before, first = samples[index-1:index+1]
    later = next(sample for sample in samples[index+1:] if sample.position != first.position)
    predicted = tuple(p + v / 30 for p, v in zip(first.position, later.velocity))
    error = dist(predicted, later.position)
    if error > 0.02 or separation(first.flight_axis, first.velocity) > 0.25:
        raise ValueError(f"{trial}: velocity did not match observed flight")
    if not all(map(isfinite, before.mount_axis)):
        raise ValueError(f"{trial}: invalid pre-shot mount")
    if abs(hypot(*before.mount_axis) - 1.0) > 0.002 or separation(before.mount_axis, first.birth_axis) > 5:
        raise ValueError(f"{trial}: pre-shot mount and birth axis do not agree")
    return {
        "weapon": weapon,
        "command_deg": command,
        "first_sample_index": first.frame,
        "pre_shot_mount_axis_xyz": before.mount_axis,
        "pre_shot_mount_elevation_deg": elevation(before.mount_axis),
        "launch_basis_axis_xyz": first.birth_axis,
        "launch_basis_elevation_deg": elevation(first.birth_axis),
        "initial_velocity_xyz": first.velocity,
        "velocity_elevation_deg": elevation(first.velocity),
        "velocity_minus_launch_basis_deg": elevation(first.velocity) - elevation(first.birth_axis),
        "velocity_minus_pre_shot_mount_deg": elevation(first.velocity) - elevation(before.mount_axis),
        "position_integration_error": error,
    }


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("captures", type=Path, help="local debugger memory captures")
    args = parser.parse_args()
    output = Path(__file__).resolve().parent.parent / "p0300_measure_launch_vectors"
    output.mkdir(exist_ok=True)
    result = output / "launch-vectors.json"
    result.unlink(missing_ok=True)
    trials = [
        ("t60", "Tungsten AP", 60), ("b60", "Argon beam", 60),
        ("t76", "Tungsten AP", 76), ("b76r", "Argon beam", 76),
        ("t76r", "Tungsten AP, fresh process repeat", 76),
    ]
    measurements = [measure(args.captures, *trial) for trial in trials]
    result.write_text(json.dumps(measurements, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()

