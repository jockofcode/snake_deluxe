require "sdl"

SDL::Log.open("/tmp/sdl_snake_deluxe.log")

CELL = 16
COLS = 50
ROWS = 34
WIDTH  = CELL * COLS
HEIGHT = CELL * ROWS + 30

MOVE_INTERVAL_START = 110
MOVE_INTERVAL_MIN   = 45
SPEEDUP_EVERY       = 5 # foods eaten
SPEEDUP_STEP        = 4 # ms

LAYOUT_NAMES = ["Open Field", "Bars", "Pillars"]

R_KEY = "r".ord
M_KEY = "m".ord
T_KEY = "t".ord

# obstacles is a list of encoded (y * COLS + x) positions rather than
# [x, y] pairs: a Spinel compiler bug corrupts the first element of a
# 2-element array literal pushed via `array.push([a, b])` from inside a
# `while` loop once that push site executes more than once per call --
# the second element is unaffected. Encoding as a single flat Integer
# sidesteps it.
def encode_pos(x, y)
  y * COLS + x
end

def pos_x(pos)
  pos % COLS
end

def pos_y(pos)
  pos / COLS
end

def build_obstacles(layout_idx)
  cells = []

  if layout_idx == 1
    gap_lo = COLS / 2 - 1
    gap_hi = COLS / 2 + 1
    rows   = [10, ROWS - 10]
    rows.each do |row|
      x = 5
      while x < COLS - 5
        cells.push(encode_pos(x, row)) unless x >= gap_lo && x <= gap_hi
        x += 1
      end
    end
  elsif layout_idx == 2
    positions = [[10, 8], [10, ROWS - 8], [COLS - 11, 8], [COLS - 11, ROWS - 8], [COLS / 2, ROWS / 2]]
    positions.each do |p|
      dy = -1
      while dy <= 1
        cells.push(encode_pos(p[0], p[1] + dy))
        dy += 1
      end
    end
  end

  cells
end

def occupied?(cell, snake, obstacles)
  snake.include?(cell) || obstacles.include?(encode_pos(cell[0], cell[1]))
end

def random_cell
  [rand(COLS), rand(ROWS)]
end

def spawn_food(snake, obstacles)
  cell = random_cell
  while occupied?(cell, snake, obstacles)
    cell = random_cell
  end
  cell
end

def reset_state(layout_idx, wrap)
  cx = COLS / 2
  cy = ROWS / 2
  snake = [[cx, cy], [cx - 1, cy], [cx - 2, cy]]
  obstacles = build_obstacles(layout_idx)

  {
    snake:         snake,
    dir:           [1, 0],
    next_dir:      [1, 0],
    obstacles:     obstacles,
    layout_idx:    layout_idx,
    wrap:          wrap,
    food:          spawn_food(snake, obstacles),
    score:         0,
    foods_eaten:   0,
    move_interval: MOVE_INTERVAL_START,
    game_over:     false,
  }
end

def wrap_coord(v, max)
  v = v + max if v < 0
  v = v - max if v >= max
  v
end

def step_snake(state)
  state[:dir] = state[:next_dir]

  snake = state[:snake]
  dir   = state[:dir]
  head  = snake[0]
  nx = head[0] + dir[0]
  ny = head[1] + dir[1]

  if state[:wrap]
    nx = wrap_coord(nx, COLS)
    ny = wrap_coord(ny, ROWS)
    hit_wall = false
  else
    hit_wall = nx < 0 || nx >= COLS || ny < 0 || ny >= ROWS
  end

  new_head = [nx, ny]
  hit_self  = !hit_wall && snake.include?(new_head)
  hit_block = !hit_wall && state[:obstacles].include?(encode_pos(nx, ny))

  if hit_wall || hit_self || hit_block
    state[:game_over] = true
    return
  end

  snake.insert(0, new_head)

  if new_head == state[:food]
    state[:score]       = state[:score] + 1
    state[:foods_eaten] = state[:foods_eaten] + 1
    state[:food]        = spawn_food(snake, state[:obstacles])

    if state[:foods_eaten] % SPEEDUP_EVERY == 0 && state[:move_interval] > MOVE_INTERVAL_MIN
      state[:move_interval] = state[:move_interval] - SPEEDUP_STEP
    end
  else
    snake.pop
  end
end

def render(renderer, font, state)
  bg = SDL::Color::BLACK
  renderer.draw_color(bg[0], bg[1], bg[2], bg[3])
  renderer.clear

  ob = SDL::Color::GRAY
  renderer.draw_color(ob[0], ob[1], ob[2], ob[3])
  state[:obstacles].each do |cell|
    renderer.fill_rect(pos_x(cell) * CELL, 30 + pos_y(cell) * CELL, CELL - 1, CELL - 1)
  end

  food = state[:food]
  fc = SDL::Color::RED
  renderer.draw_color(fc[0], fc[1], fc[2], fc[3])
  renderer.fill_rect(food[0] * CELL, 30 + food[1] * CELL, CELL - 1, CELL - 1)

  state[:snake].each_with_index do |seg, i|
    color = i == 0 ? SDL::Color::YELLOW : SDL::Color::GREEN
    renderer.draw_color(color[0], color[1], color[2], color[3])
    renderer.fill_rect(seg[0] * CELL, 30 + seg[1] * CELL, CELL - 1, CELL - 1)
  end

  border = SDL::Color::GRAY
  renderer.draw_color(border[0], border[1], border[2], border[3])
  renderer.draw_rect(0, 30, WIDTH - 1, HEIGHT - 31)

  hud = SDL::Color::WHITE
  wrap_label = state[:wrap] ? "Wrap: ON" : "Wrap: OFF"
  layout_label = "Layout: #{LAYOUT_NAMES[state[:layout_idx]]}"
  status = "Score #{state[:score]}   #{wrap_label} (T)   #{layout_label} (M)"
  status = "GAME OVER -- score #{state[:score]}  --  R to restart" if state[:game_over]
  renderer.draw_text(font, status, 6, 4, hud[0], hud[1], hud[2], hud[3])

  renderer.present
end

SDL::Screen.open("Snake: Deluxe", width: WIDTH, height: HEIGHT) do |window, renderer|
  window.title = "Snake: Deluxe"

  font       = SDL::Font.bundled(SDL::Fonts::VT323_NAME, 22)
  layout_idx = 0
  wrap       = false
  state      = reset_state(layout_idx, wrap)
  last_move  = SDL::Screen.ticks
  running    = true

  while running
    while (event_type = SDL::Event.poll)
      if event_type == LibSDL::QUIT
        running = false
      elsif event_type == LibSDL::KEYDOWN
        key = SDL::Event.key_sym

        if key == LibSDL::K_ESCAPE
          running = false
        elsif key == R_KEY
          state     = reset_state(state[:layout_idx], state[:wrap])
          last_move = SDL::Screen.ticks
        elsif key == M_KEY
          layout_idx = (state[:layout_idx] + 1) % LAYOUT_NAMES.length
          state      = reset_state(layout_idx, state[:wrap])
          last_move  = SDL::Screen.ticks
        elsif key == T_KEY
          state[:wrap] = !state[:wrap]
        elsif !state[:game_over]
          if key == LibSDL::K_UP && state[:dir] != [0, 1]
            state[:next_dir] = [0, -1]
          elsif key == LibSDL::K_DOWN && state[:dir] != [0, -1]
            state[:next_dir] = [0, 1]
          elsif key == LibSDL::K_LEFT && state[:dir] != [1, 0]
            state[:next_dir] = [-1, 0]
          elsif key == LibSDL::K_RIGHT && state[:dir] != [-1, 0]
            state[:next_dir] = [1, 0]
          end
        end
      end
    end

    if !state[:game_over] && SDL::Screen.ticks - last_move >= state[:move_interval]
      last_move = last_move + state[:move_interval]
      step_snake(state)
    end

    render(renderer, font, state)
    SDL::Screen.delay(16)
  end

  font.close
end
