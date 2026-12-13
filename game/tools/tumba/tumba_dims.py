"""tumba_dims.py -- the ONE place every tomb dimension lives (router family arquitectura: no copies).

The generator, the showcase and the gates import this file; a theme JSON may not alter FIXED
(recetas/stone_theme.load_theme raises ThemeContractError). Blender datum = Godot scene axes:
Blender x = Godot x, Blender y = -Godot z (so the far wall at Godot z = -4.0 is Blender y = +4.0 and
its face looks toward -y, where the camera is). Source: tumba_preflight.md section 4d + Decisions.
"""
import os

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
BLEND = os.path.join(HERE, "tumba_wall_stage1.blend")

# FIXED across all themes (change = a different asset, not a theme).
FIXED = {
    "hall": {"L": 19.0, "D": 6.0, "apex_default": 5.5, "springline": 2.4},
    "far_wall": {"x0": -8.8, "x1": 10.2, "z_godot": -4.0, "H": 2.4, "thickness": 0.9},
    # panel_top_req: stage-1 test panels cannot reach the mouth's real 2.4 m (it equals the springline,
    # the wall has no course above it); R8 trapezoid_portal owns the real mouth. The opening top snaps
    # to the course boundary nearest this value and the course above it is the bridging lintel.
    "mouth": {"cx": 7.1, "width_default": 1.9, "panel_top_req": 2.0},
    "corridor": {"width": 1.3, "height": 2.6},
    "frieze": {"band_h": 0.5, "y0": 1.9},
}

FAR_WALL_Y = -FIXED["far_wall"]["z_godot"]          # Blender y of the wall face plane (+4.0)
MANNEQUIN_HALL = (0.9, -1.9, 0.0)                    # Godot (0.9, 1.9): the v1.2 ScaleRef post
MANNEQUIN_MOUTH = (7.1, FAR_WALL_Y - 0.5, 0.0)       # Godot (7.1, -3.5): in front of the mouth
CAMERA = {"pos": (-0.3, -7.4, 1.6), "yaw_deg": -6.0, "fov_v_deg": 58.0}   # title_screen.gd constants
FIRE = (-0.6, -0.6, 0.5)                             # Godot fire (-0.6, 0.5, 0.6)

THEMES = ("default", "jungle")
JUNGLE_DX = 30.0                                     # the jungle panel sits 30 m to +x of the default one

# Value ramp for R1 (Joan picks). Row A pairs block scale with course irregularity (preflight section 5);
# row B varies the joint recess at the default block settings. Panels are 3.0 m wide, full wall height.
RAMP_W = 3.0
RAMP_PITCH = 3.5
RAMP_A = [{"label": "A1  scale x0.85 / irregularity 10 %", "scale": 0.85, "irregularity": 0.10},
          {"label": "A2  scale x1.00 / irregularity 20 % (default)", "scale": 1.0, "irregularity": 0.20},
          {"label": "A3  scale x1.20 / irregularity 30 %", "scale": 1.2, "irregularity": 0.30}]
RAMP_B = [{"label": "B1  joint recess 15 mm", "recess_mm": 15.0},
          {"label": "B2  joint recess 20 mm (default)", "recess_mm": 20.0},
          {"label": "B3  joint recess 25 mm", "recess_mm": 25.0}]
RAMP_X0 = {"A": 60.0, "B": 80.0}                     # x origin of each ramp row in the scene
