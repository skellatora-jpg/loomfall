"""Shared setup for quadruped recipes. Segments: body (pivot = hips), head, tail, uleg, lleg.
Everything is authored in hips space (Godot axes, hips at the origin). One leg is authored at the
front-left leg position; the game reuses that mesh for all four legs."""


def setup(u, length, height, leg_len, lx, lz, head_pos, tail=True):
    half = leg_len * 0.5
    leg = (-lx, 0.0, -lz)
    u.pivot_override.update({"body": (0, 0, 0), "head": head_pos, "uleg": leg,
                             "lleg": (leg[0], -half, leg[2])})
    if tail:
        u.pivot_override["tail"] = (0, 0.1, length * 0.5)
    return leg, half
