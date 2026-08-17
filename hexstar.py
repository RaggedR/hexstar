"""
HexStar Screensaver — Psychedelic Edition
Islamic geometric art with hexagonal symmetry — Stars of David
emerging from interlaced tessellation patterns.
Hue-cycling, trails, wave interference, morphing geometry.

Controls:
  ESC / Q  — quit
  SPACE    — pause / resume animation
  F        — toggle fullscreen
"""

import colorsys
import math
import pygame
import sys

# ── Constants ────────────────────────────────────────────────────────
BG = (10, 12, 28)
TRAIL_ALPHA = 38  # lower = longer trails


# ── Color helpers ────────────────────────────────────────────────────

def hue_to_rgb(hue, saturation=0.8, value=1.0):
    """Convert HSV hue (0..1) to RGB tuple (0..255)."""
    r, g, b = colorsys.hsv_to_rgb(hue % 1.0, saturation, value)
    return (int(r * 255), int(g * 255), int(b * 255))


def lerp_color(c1, c2, t):
    t = max(0.0, min(1.0, t))
    return tuple(int(a + (b - a) * t) for a, b in zip(c1, c2))


# ── Geometry helpers ─────────────────────────────────────────────────

def hex_corner(cx, cy, size, i, angle_offset=0):
    angle = math.radians(60 * i + angle_offset)
    return (cx + size * math.cos(angle),
            cy + size * math.sin(angle))


def hex_corners(cx, cy, size, angle_offset=0):
    return [hex_corner(cx, cy, size, i, angle_offset) for i in range(6)]


def star_of_david_lines(cx, cy, size):
    corners = hex_corners(cx, cy, size, angle_offset=30)
    tri1 = [corners[0], corners[2], corners[4]]
    tri2 = [corners[1], corners[3], corners[5]]
    lines = []
    for tri in [tri1, tri2]:
        for i in range(3):
            lines.append((tri[i], tri[(i + 1) % 3]))
    return lines


def hexagonal_grid_centers(w, h, size):
    horiz = size * 2
    vert = size * math.sqrt(3)
    cols = int(w / (horiz * 0.75)) + 3
    rows = int(h / vert) + 3
    for col in range(-1, cols):
        for row in range(-1, rows):
            cx = col * horiz * 0.75
            cy = row * vert + (col % 2) * vert / 2
            yield col, row, cx, cy


def interlace_pattern_lines(cx, cy, size, morph=0.0):
    """
    Islamic interlace with morphing inner radius.
    morph: 0..1 controls inner hexagon size oscillation.
    """
    outer = hex_corners(cx, cy, size, angle_offset=30)
    inner_ratio = 0.35 + 0.3 * morph
    inner = hex_corners(cx, cy, size * inner_ratio, angle_offset=30)

    midpoints = []
    for i in range(6):
        mx = (outer[i][0] + outer[(i + 1) % 6][0]) / 2
        my = (outer[i][1] + outer[(i + 1) % 6][1]) / 2
        midpoints.append((mx, my))

    lines = []
    for i in range(6):
        lines.append((midpoints[i], inner[i]))
        lines.append((midpoints[i], outer[i]))
        lines.append((midpoints[i], outer[(i + 1) % 6]))
        # Extra spokes: inner to opposite inner for complexity
        lines.append((inner[i], inner[(i + 3) % 6]))

    # Inner hexagon
    for i in range(6):
        lines.append((inner[i], inner[(i + 1) % 6]))

    return lines


def rosette_lines(cx, cy, size, petals=6, phase=0):
    """Rosette overlay — common in both traditions."""
    lines = []
    for i in range(petals):
        a1 = math.radians(360 * i / petals + phase)
        a2 = math.radians(360 * ((i + 2) % petals) / petals + phase)
        p1 = (cx + size * math.cos(a1), cy + size * math.sin(a1))
        p2 = (cx + size * math.cos(a2), cy + size * math.sin(a2))
        lines.append((p1, p2))
    return lines


# ── Animation ────────────────────────────────────────────────────────

class HexStarScreensaver:
    def __init__(self, width=1200, height=800):
        pygame.init()
        self.width = width
        self.height = height
        self.fullscreen = False
        self.screen = pygame.display.set_mode((width, height), pygame.RESIZABLE)
        pygame.display.set_caption("HexStar — Psychedelic Islamic-Jewish Art")
        self.clock = pygame.time.Clock()
        self.time = 0.0
        self.paused = False
        self.hex_size = 60
        # Trail surface — semi-transparent overlay each frame
        self.trail_surface = pygame.Surface((width, height), pygame.SRCALPHA)

    def _rebuild_surfaces(self):
        self.trail_surface = pygame.Surface(
            (self.width, self.height), pygame.SRCALPHA
        )

    def toggle_fullscreen(self):
        self.fullscreen = not self.fullscreen
        if self.fullscreen:
            self.screen = pygame.display.set_mode((0, 0), pygame.FULLSCREEN)
            info = pygame.display.Info()
            self.width = info.current_w
            self.height = info.current_h
        else:
            self.width, self.height = 1200, 800
            self.screen = pygame.display.set_mode(
                (self.width, self.height), pygame.RESIZABLE
            )
        self._rebuild_surfaces()

    def draw_frame(self):
        t = self.time

        # ── Trail effect: darken previous frame instead of clearing ──
        fade = pygame.Surface((self.width, self.height))
        fade.fill(BG)
        fade.set_alpha(TRAIL_ALPHA)
        self.screen.blit(fade, (0, 0))

        # ── Global hue cycle ─────────────────────────────────────
        base_hue = (t * 0.04) % 1.0  # slow full-spectrum cycle

        # ── Multiple wave sources for interference ───────────────
        cx_screen = self.width / 2
        cy_screen = self.height / 2
        max_dim = math.sqrt(self.width ** 2 + self.height ** 2)

        # Three waves at different speeds and origins
        wave1_r = (t * 120) % max_dim
        wave2_r = (t * 80 + 300) % max_dim
        wave3_r = (t * 50 + 600) % max_dim

        # Breathing hex size
        breath = math.sin(t * 0.25) * 0.1
        hex_size = self.hex_size * (1.0 + breath)

        for col, row, cx, cy in hexagonal_grid_centers(
            self.width, self.height, hex_size
        ):
            dx = cx - cx_screen
            dy = cy - cy_screen
            dist = math.sqrt(dx * dx + dy * dy)
            angle_to_center = math.atan2(dy, dx)

            # ── Wave interference ────────────────────────────────
            w1 = math.exp(-((dist - wave1_r) ** 2) / 15000)
            w2 = math.exp(-((dist - wave2_r) ** 2) / 20000)
            w3 = math.exp(-((dist - wave3_r) ** 2) / 25000)
            wave = min(1.0, w1 + w2 + w3)

            # ── Per-cell hue: spatial + temporal ─────────────────
            cell_hue = (base_hue
                        + dist * 0.001
                        + angle_to_center / (2 * math.pi) * 0.3
                        + wave * 0.15)

            # ── Rotation: spiral + wobble ────────────────────────
            spiral = angle_to_center * 0.5  # cells rotate based on angle from center
            wobble = math.sin(dist * 0.008 + t * 0.7) * 25
            pulse_rot = math.sin(t * 0.4 + dist * 0.005) * 10
            cell_angle = t * 8 + spiral * math.degrees(1) + wobble + pulse_rot

            # ── Morph factor for interlace ───────────────────────
            morph = (math.sin(t * 0.6 + dist * 0.01) + 1) / 2

            # ── Size pulsation per cell ──────────────────────────
            size_pulse = 1.0 + 0.15 * math.sin(t * 0.8 + dist * 0.007)

            # ── Draw interlace pattern ───────────────────────────
            interlace_hue = cell_hue + 0.15
            brightness = 0.5 + 0.5 * wave
            interlace_color = hue_to_rgb(interlace_hue, 0.7, brightness)

            for p1, p2 in interlace_pattern_lines(
                cx, cy, hex_size * 0.95 * size_pulse, morph
            ):
                rp1 = self._rotate(p1, cx, cy, cell_angle)
                rp2 = self._rotate(p2, cx, cy, cell_angle)
                pygame.draw.aaline(self.screen, interlace_color, rp1, rp2)

            # ── Draw rosette overlay ─────────────────────────────
            rosette_hue = cell_hue + 0.5
            rosette_bright = 0.3 + 0.4 * wave
            rosette_color = hue_to_rgb(rosette_hue, 0.6, rosette_bright)
            rosette_phase = t * 20 + dist * 0.1

            for p1, p2 in rosette_lines(
                cx, cy, hex_size * 0.4 * size_pulse, petals=6, phase=rosette_phase
            ):
                rp1 = self._rotate(p1, cx, cy, cell_angle * 0.5)
                rp2 = self._rotate(p2, cx, cy, cell_angle * 0.5)
                pygame.draw.aaline(self.screen, rosette_color, rp1, rp2)

            # ── Draw Star of David ───────────────────────────────
            star_hue = cell_hue
            star_bright = 0.6 + 0.4 * wave
            star_color = hue_to_rgb(star_hue, 0.9, star_bright)

            star_size = hex_size * (0.45 + 0.2 * math.sin(t * 0.5 + dist * 0.005))
            star_size *= size_pulse
            for p1, p2 in star_of_david_lines(cx, cy, star_size):
                rp1 = self._rotate(p1, cx, cy, cell_angle)
                rp2 = self._rotate(p2, cx, cy, cell_angle)
                pygame.draw.aaline(self.screen, star_color, rp1, rp2)

            # ── Outer hexagon border ─────────────────────────────
            hex_pts = hex_corners(cx, cy, hex_size * size_pulse, angle_offset=30)
            rotated_hex = [self._rotate(p, cx, cy, cell_angle) for p in hex_pts]
            border_color = hue_to_rgb(cell_hue + 0.33, 0.4, 0.25 + 0.2 * wave)
            pygame.draw.aalines(self.screen, border_color, True, rotated_hex)

    def _rotate(self, point, cx, cy, angle_deg):
        a = math.radians(angle_deg)
        dx = point[0] - cx
        dy = point[1] - cy
        cos_a = math.cos(a)
        sin_a = math.sin(a)
        return (cx + dx * cos_a - dy * sin_a,
                cy + dx * sin_a + dy * cos_a)

    def run(self):
        running = True
        while running:
            for event in pygame.event.get():
                if event.type == pygame.QUIT:
                    running = False
                elif event.type == pygame.KEYDOWN:
                    if event.key in (pygame.K_ESCAPE, pygame.K_q):
                        running = False
                    elif event.key == pygame.K_SPACE:
                        self.paused = not self.paused
                    elif event.key == pygame.K_f:
                        self.toggle_fullscreen()
                elif event.type == pygame.VIDEORESIZE:
                    if not self.fullscreen:
                        self.width, self.height = event.w, event.h
                        self.screen = pygame.display.set_mode(
                            (self.width, self.height), pygame.RESIZABLE
                        )
                        self._rebuild_surfaces()

            if not self.paused:
                self.time += 1 / 60.0

            self.draw_frame()
            pygame.display.flip()
            self.clock.tick(60)

        pygame.quit()
        sys.exit()


if __name__ == "__main__":
    saver = HexStarScreensaver()
    saver.run()
