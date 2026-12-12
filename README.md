# Lantern Wall

An iPad controller and a projector display for an interactive lantern wall.

- **Controller** (`site/index.html`): a live picture of the whole exhibit. Tap any lantern to open it with
  three choices: **A** draw, **B** write, **C** change the light. The main lantern pulses to draw people in.
- **Projector** (`site/projector.html`): rear projection through hanging lanterns. Light is only ever
  painted inside the lantern shapes (everything else stays pure black), and the output is mirrored so it
  reads correctly from the front. Each lantern shows the color, drawing or text visitors send it;
  lanterns nobody has changed breathe and drift through warm colors, and every lantern echoes each new
  visitor's color.
- **Netlify** hosts the pages. **Supabase** stores the lanterns, the drawings (as PNGs), and pushes
  every change to the projector instantly. There's no server of your own to run.

## One-time setup (about 15 minutes)

### 1. Supabase

1. Create a free project at [supabase.com](https://supabase.com).
2. Open `supabase/setup.sql` and change `admin_code` near the top: what the projector needs for
   calibration and resets. Keep it to yourself. The iPad needs no code.
3. In Supabase go to **SQL Editor → New query**, paste the whole file, and click **Run**.
   It creates the lanterns table, the image bucket, live updates, and the permissions.
4. Go to **Project Settings → API** (or the **Connect** button) and copy the **Project URL** and the
   **anon public** key.

### 2. Config

Paste those two values into `site/config.js`:

```js
window.LANTERN_CONFIG = {
  supabaseUrl: 'https://abcdefgh.supabase.co',
  supabaseAnonKey: 'eyJhbGciOi...',
  bucket: 'lanterns'
};
```

The anon key is meant to be public. Anyone with the site can send drawings, text and colors;
calibration and resets need the admin code, which is checked inside the database.

### 3. Netlify

Pick one:

- **Drag and drop:** at [app.netlify.com/drop](https://app.netlify.com/drop), drag the `site` folder in.
  To update later, open the site in Netlify → **Deploys** → drag the folder again.
- **From GitHub:** push this repo, then **Add new site → Import from Git**. `netlify.toml` already
  tells Netlify to publish `site/` with no build step. Every push redeploys.

You'll get a URL like `https://lantern-wall.netlify.app`.

### 4. Calibrate once

1. On the projector laptop, open `https://YOUR-SITE.netlify.app/projector.html?admin=YOUR-ADMIN-CODE`.
   The code in the link is remembered on that laptop, then removed from the address bar.
2. Press `F` for full screen, then `C` to calibrate.
3. Drag each shape onto its real lantern. Drag any corner square to resize, or any edge (the small
   mid-edge bars) to stretch or squeeze just that side; hold Shift to keep the shape's proportions and just scale it. Drag just outside a shape's edge, or its round knob, to rotate
   (Shift snaps to 15°). Arrow keys nudge the selected one, `,` `.` turn it (hold Shift for bigger steps).
   `Ctrl+Z` / `Cmd+Z` undoes the last change (moves, resizes, turns, edges, flip); add Shift (or `Ctrl+Y`) to redo.
   Rotation needs `supabase/migrate-rotation.sql` run once in Supabase, or turns won't be saved.
   If the panel is in the way, click **Move this panel**.
4. Press `S` to save. Positions are stored in Supabase, so they survive restarts and redeploys.

### 5. Set up the iPad

Open `https://YOUR-SITE.netlify.app/` in Safari, then tap **Share → Add to Home Screen**.
The home-screen icon opens straight to the wall.

## Links to give your team

| Device | Link |
|---|---|
| Projector laptop | `https://YOUR-SITE.netlify.app/projector.html` |
| iPad | `https://YOUR-SITE.netlify.app/` |

`TEAM-GUIDE.md` is a one-page version of this for teammates.

## Changing the lanterns

Edit `site/layout.js`. The five lanterns come from the laser-cut file (`laser cut.svg`): the main frame,
the balloon, the four-petal flower, the large egg ring and the small ring, each hung separately.
The cut file lays them lengthwise on the board; `LANTERN_ROTATE` (default `-90`, counterclockwise) turns
them to how they hang. Use `90` if they come out the wrong way round. Each entry:

```js
{ name: 'Large egg ring', shape: 'path', color: '#f2c35b', cx: 0.8342, cy: 0.3478, size: 0.2135, aspect: 0.8743,
  svgBox: [...], path: 'M0.0178 0.6383 L... Z' }
```

| Field | Meaning |
|---|---|
| `path` | The lit area: the lantern's real inner openings as an SVG path (absolute `M`/`L`/`C`/`Z`), normalized to the lantern's bounding box (0 to 1), in the cut file's orientation. Each opening is lit separately, so the strips between the balloon's and flower's openings stay dark. |
| `interactive` | `true` for the one main lantern: featured big in the middle of the iPad picture and opened by the iPad's prompt. Leave it out on the others. Visitors can customize every lantern (needs `supabase/migrate-all-lanterns-editable.sql` on databases set up before it). |
| `cx`, `cy` | Center of the lantern as it hangs, 0 to 1 across and down the wall |
| `size` | Width as it hangs, as a fraction of the wall width |
| `aspect` | Width ÷ height as it hangs |
| `color` | Starting light color, `#rrggbb` or `off` |
| `shape` | `path` when there's a path; otherwise a fallback outline: `capsule`, `circle`, `oval`, `oblong`, `rect` or `square` |

Each lantern's drawing canvas and exported PNG match its bounding box; drawings only show in its lit area.

Redeploy, then on the projector press `C` → **Reset to layout.js** (click twice to confirm).
This replaces every lantern, so recalibrate afterward.

## Admin tools (projector page, `C`)

- **Save positions** (`S`): stores calibration and the mirroring setting.
- **Edge** slider (or `[` / `]`, 1 px at a time): how far inside each opening's edge the light stops.
  Click a lantern to set just that one (**Use default** undoes it); with nothing selected it sets the
  default for every lantern you haven't set. Each lantern's edge shows under its number. Remembered on that laptop.
- **Flip** (`X`): mirrors the output left/right. On for rear projection (default `MIRROR_X` in `projector.js`).
  While mirrored, stand in front of the lanterns to calibrate: moving the mouse right moves the shape right as seen from the front.
- **Clear all drawings**: wipes every drawing, keeps colors and positions. Good between sessions.
- **Restore laser-cut shape**: puts the selected lantern (or every lantern, with none selected) back to its
  real laser-cut proportions, keeping its position, size and turn. Press `S` to save.
- **Reset to layout.js**: rebuilds all lanterns from `layout.js`. Clears drawings and calibration.

To change the admin code, edit it in the "Access codes" block of `setup.sql` and run just that
block in the SQL Editor.

## How it works

| Action | What happens |
|---|---|
| Draw / text | The iPad renders a transparent PNG at the lantern's proportions, uploads it to the `lanterns` storage bucket, then calls `set_lantern_image` |
| Clear and send | `set_lantern_image` with no image |
| Change light | `set_lantern_color` |
| Projector | Subscribes to changes on the `lanterns` table and fades each update in |

All writes go through database functions; the admin ones check the admin code. The website can't
edit the table directly or read the codes.

## Files

```
site/                  what Netlify publishes
  index.html           iPad controller
  controller.js / .css
  projector.html       projector display + calibration
  projector.js
  lw.js                Supabase connection, uploads, admin code
  config.js            your Supabase URL + anon key
  layout.js            the list of lanterns
supabase/setup.sql     run once in the Supabase SQL Editor (fresh installs)
supabase/migrate-main-lantern.sql   upgrade an existing database to the main-lantern setup
supabase/migrate-lantern-paths.sql  then this: adds the `path` column for the real cut shapes
supabase/migrate-all-lanterns-editable.sql  then this: lets visitors customize every lantern
netlify.toml           tells Netlify to publish site/
TEAM-GUIDE.md          one-page guide for the showcase
```

## Tuning the projector

Everything worth tuning on the real lanterns is in the `CONFIG` block at the top of `site/projector.js`:
`MIRROR_X`, `EDGE_INSET` (how far inside every edge of each opening the light stops), breathing, the main lantern's
ambient strength, drift colors, echo timing. Keys on the projector: `F` fullscreen, `C` calibrate,
`A` ambient on/off, `R` preview a reveal, `M` sound, `H` help. `projector.html?demo` previews
layout.js locally without Supabase.

## Good to know

- **Free Supabase projects pause after about a week without use.** Open the site once in the days
  before the showcase. If it's paused, the Supabase dashboard has a Restore button.
- Both devices need internet. Campus Wi-Fi is fine, since nothing talks device to device.
- Every send stores a new PNG, and old ones stay in the bucket. That's fine for a showcase. To
  clean up, empty the `lanterns` bucket in Supabase **Storage** after running **Clear all drawings**.
- Calibration uses rectangles. If the projector hits the wall at a steep angle, the next step is a
  four-corner warp per lantern.
