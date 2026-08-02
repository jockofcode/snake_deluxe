# Snake: Deluxe

An extended riff on [sdl](https://github.com/jockofcode/sdl)'s own bundled Snake example — bigger
board, maze obstacles, a speed ramp, and a wraparound toggle — built with
[Spinel](https://github.com/matz/spinel) and `sdl`, a demo of the sdl bindings.

## Requirements

- Spinel (`spin`)
- SDL3, statically linked via the `sdl` package — no `brew install` needed at build or run time

## Install Spinel

With `asdf`:

```bash
asdf plugin add spinel https://github.com/jockofcode/asdf-spinel
asdf install spinel master
asdf set -u spinel master   # make it the default (~/.tool-versions)
```

Or build it from source:

```bash
git clone https://github.com/matz/spinel.git
cd spinel
make
export PATH="$PWD/bin:$PATH"
cd -
```

## Play

```sh
spin run snake_deluxe
```

Or build first and run the binary directly:

```sh
spin build
./build/bin/snake_deluxe
```

## Controls

| Key | Action |
|---|---|
| Arrow keys | Steer |
| M | Cycle maze layout (None / Cross / Pillars) |
| T | Toggle wraparound vs. wall-kills-you |
| R | Restart (after game over) |
| Esc | Quit |

## What's different from the original `snake.rb`

- Bigger board (50x34 instead of 40x30)
- Three selectable layouts (`M` to cycle, resets the run): Open Field, Bars (two gapped walls),
  and Pillars (five 3-cell blocks)
- Speed ramp: `MOVE_INTERVAL` shrinks every 5 food pickups, down to a 45ms floor
- `T` toggles whether the edges wrap around or kill the snake on contact, any time
