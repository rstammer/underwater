# The photo album. Reopens Game.
#
# The roll (state.film_roll) answers "what has he got of each species", which is
# what the magazine pays for, and it pays for a species once. This is the other
# thing a photograph is: a picture. Every exposure is kept as what the frame
# actually held — which animals, where in it, how deep, on which day — so it
# can be drawn again later, however often it has been looked at and whether or
# not it ever earned anything.
#
# Pictures ride on the film until it is developed (state.film_photos) and are
# lost with it. Developed, they go into the album (state.photos), which belongs
# to the career and is written into the book on disk.
class Game
  PHOTO_ALBUM_MAX = 300 # a long career's worth; past it the oldest make room
  PHOTO_BODIES_MAX = 12 # a wide frame over a reef holds more than a print needs

  # What the frame held, measured from the frame's own bottom left corner so the
  # picture can be drawn at any size. Biggest first: the subject is the biggest
  # thing in the picture, so the cap can never drop it.
  def keep_photo(species, quality, flock, rect)
    inside = framed_bodies.select { |body| body[:rect].intersect_rect?(rect) }
    inside = inside.sort_by { |body| -(body[:rect][:w] * body[:rect][:h]) }
    bodies = inside[0, PHOTO_BODIES_MAX].map do |body|
      { key: body[:species].key,
        x: (body[:rect][:x] - rect[:x]).round, y: (body[:rect][:y] - rect[:y]).round,
        w: body[:rect][:w].round, h: body[:rect][:h].round, flip: !!body[:flip] }
    end

    state.film_photos ||= []
    state.film_photos << { key: species.key, quality: quality, flock: flock,
                           day: state.day, sector: shot_sector, depth: current_depth,
                           w: rect[:w].round, h: rect[:h].round, bodies: bodies }
  end

  # Developing: everything on the film goes into the album, newest at the end.
  def file_photos
    added = (state.film_photos || []).length
    album = (state.photos || []) + (state.film_photos || [])
    album = album[-PHOTO_ALBUM_MAX, PHOTO_ALBUM_MAX] if album.length > PHOTO_ALBUM_MAX
    state.photos = album
    state.film_photos = []
    note_album(added) if added > 0
  end

  ALBUM_NOTE_TICKS = 240 # four seconds of a little book at the foot of the screen
  ALBUM_SOUND = "sounds/album.wav" # written by tools/make_sound_effects.rb

  # Nobody presses anything for the pictures to go into the album, so the game
  # says that they have: a small bell and a line with a book beside it.
  def note_album(count)
    state.album_note = { count: count, at: Kernel.tick_count }
    outputs.sounds << ALBUM_SOUND
  end

  def album_message
    note = state.album_note
    return nil unless note
    return nil if Kernel.tick_count - note[:at] > ALBUM_NOTE_TICKS

    text = note[:count] == 1 ? "1 Foto ins Album geklebt" : "#{note[:count]} Fotos ins Album geklebt"
    { text: text, slot: SLOT_NEW, color: NEW_INK, icon: :book }
  end

  # The line waits for the darkroom: while the prints are up nothing else is
  # drawn, and four seconds would be long gone by the time he had read them.
  def renew_album_note
    state.album_note[:at] = Kernel.tick_count if state.album_note
  end

  # --- the page on the boat screen ---------------------------------------------

  ALBUM_COLS = 4
  ALBUM_ROWS = 2
  ALBUM_PER_PAGE = ALBUM_COLS * ALBUM_ROWS
  ALBUM_GAP = 16
  ALBUM_INSET = 18
  ALBUM_CAPTION_H = 44
  ALBUM_NAME_SIZE = -1
  SHALLOW_WATER = [44, 124, 172]
  DEEP_WATER = [8, 24, 48]
  DEEP_AT = 150 # metres at which a print is as dark as the water gets

  def photos_page?
    state.boat_page == :photos
  end

  def album_pages
    pages = ((state.photos || []).length + ALBUM_PER_PAGE - 1).idiv(ALBUM_PER_PAGE)
    pages < 1 ? 1 : pages
  end

  # Newest first: the page he opens is the dive he has just come back from.
  def album_page_photos
    page = state.album_page || 0
    page = album_pages - 1 if page >= album_pages
    page = 0 if page < 0
    state.album_page = page
    (state.photos || []).reverse[page * ALBUM_PER_PAGE, ALBUM_PER_PAGE] || []
  end

  def turn_album_page(by)
    state.album_page = ((state.album_page || 0) + by) % album_pages
  end

  def update_album_paging
    return unless state.game_scene == "home_menu" && photos_page?

    turn_album_page(-1) if inputs.keyboard.key_down.left
    turn_album_page(1) if inputs.keyboard.key_down.right
  end

  def album_cell_w
    inner = menu_width - MENU_PAD * 2 - ALBUM_INSET * 2
    (inner - (ALBUM_COLS - 1) * ALBUM_GAP).idiv(ALBUM_COLS)
  end

  def album_top
    body_top - 48 # under the box's heading
  end

  # As tall as two rows leave room for, which is what sets the size of a print:
  # the page is wider than it is high, so the height runs out first.
  def album_picture_h
    room = album_top - (body_bottom + 22)
    (room - (ALBUM_ROWS - 1) * ALBUM_GAP).idiv(ALBUM_ROWS) - ALBUM_CAPTION_H
  end

  def album_picture_w
    w = (album_picture_h / FRAME_ASPECT).round
    w > album_cell_w ? album_cell_w : w
  end

  # Where each print and its caption go, as plain rectangles — so a test can ask
  # whether they stay on the page and off each other without drawing anything.
  def album_cells
    w = album_cell_w
    h = album_picture_h + ALBUM_CAPTION_H
    left = menu_left + MENU_PAD + ALBUM_INSET
    top = album_top
    album_page_photos.length.times.map do |i|
      { x: left + (i % ALBUM_COLS) * (w + ALBUM_GAP),
        y: top - (i.idiv(ALBUM_COLS) + 1) * h - i.idiv(ALBUM_COLS) * ALBUM_GAP,
        w: w, h: h }
    end
  end

  def render_album_page
    count = (state.photos || []).length
    heading = "Fotos  #{count} #{count == 1 ? "Aufnahme" : "Aufnahmen"}"
    heading += "    ·    Seite #{(state.album_page || 0) + 1} / #{album_pages}" if album_pages > 1
    render_box(menu_left + MENU_PAD, body_bottom + 10,
               menu_width - MENU_PAD * 2, body_top - body_bottom - 10, heading)
    return render_empty_album if count.zero?

    shown = album_page_photos
    album_cells.each_with_index { |cell, i| render_album_photo(cell, shown[i]) }
  end

  def render_empty_album
    outputs.labels << { x: (menu_left + menu_right) / 2, y: body_top - 136,
                        text: "Noch keine Fotos. Film am Boot entwickeln, dann kleben sie hier.",
                        size_enum: 1, alignment_enum: 1, vertical_alignment_enum: 2,
                        r: MENU_DIM_INK[0], g: MENU_DIM_INK[1], b: MENU_DIM_INK[2] }
  end

  # A print with a white edge, the water it was taken in behind the animals, and
  # two lines under it: what it is, and how good, when and how deep.
  def render_album_photo(cell, photo)
    picture = { x: cell[:x], y: cell[:y] + ALBUM_CAPTION_H, w: album_picture_w, h: album_picture_h }
    outputs.sprites << { x: picture[:x], y: picture[:y], w: picture[:w], h: picture[:h],
                         r: PRINT_EDGE[0], g: PRINT_EDGE[1], b: PRINT_EDGE[2], a: 200, path: :solid }
    water = { x: picture[:x] + 3, y: picture[:y] + 3, w: picture[:w] - 6, h: picture[:h] - 6 }
    ink = water_ink(photo[:depth])
    outputs.sprites << water.merge(r: ink[0], g: ink[1], b: ink[2], path: :solid)
    album_sprites(photo, water).each { |sprite| outputs.sprites << sprite }
    render_album_flock(picture, photo[:flock].to_i)

    species = Species[photo[:key]]
    outputs.labels << { x: cell[:x], y: cell[:y] + ALBUM_CAPTION_H - 6,
                        text: species ? species.name : "?", size_enum: ALBUM_NAME_SIZE,
                        r: MENU_INK[0], g: MENU_INK[1], b: MENU_INK[2] }
    outputs.labels << { x: cell[:x], y: cell[:y] + ALBUM_CAPTION_H - 26,
                        text: "#{photo[:quality]}  ·  Tag #{photo[:day]}  ·  #{photo[:depth]} m",
                        size_enum: ALBUM_NAME_SIZE,
                        r: MENU_DIM_INK[0], g: MENU_DIM_INK[1], b: MENU_DIM_INK[2] }
  end

  # How many of them it is a picture of, in the corner of the print rather than
  # in the caption: the longest names leave no room beside them.
  def render_album_flock(picture, flock)
    return if flock < 2

    outputs.labels << { x: picture[:x] + picture[:w] - 10, y: picture[:y] + picture[:h] - 8,
                        text: "× #{flock}", size_enum: 0, alignment_enum: 2,
                        r: NEW_BADGE[0], g: NEW_BADGE[1], b: NEW_BADGE[2] }
  end

  # Lighter near the surface, darker the deeper it was taken.
  def water_ink(depth)
    t = depth.to_f / DEEP_AT
    t = 1.0 if t > 1.0
    3.times.map { |i| (SHALLOW_WATER[i] + (DEEP_WATER[i] - SHALLOW_WATER[i]) * t).round }
  end

  # The animals of a photo, scaled into a rectangle on the screen. An animal the
  # frame cut is drawn cut: only the part of its sprite that was inside.
  def album_sprites(photo, picture)
    scale = picture[:w] / photo[:w].to_f
    (photo[:bodies] || []).map do |body|
      species = Species[body[:key]]
      next unless species

      left = [body[:x], 0].max
      right = [body[:x] + body[:w], photo[:w]].min
      bottom = [body[:y], 0].max
      top = [body[:y] + body[:h], photo[:h]].min
      next if right <= left || top <= bottom

      # How much of the sprite fell outside on each side, as a share of it.
      cut_left = (left - body[:x]) / body[:w].to_f
      cut_right = (body[:x] + body[:w] - right) / body[:w].to_f
      cut_bottom = (bottom - body[:y]) / body[:h].to_f
      shown_w = 1.0 - cut_left - cut_right
      shown_h = (top - bottom) / body[:h].to_f
      { x: picture[:x] + left * scale, y: picture[:y] + bottom * scale,
        w: (right - left) * scale, h: (top - bottom) * scale,
        path: species.sheet, flip_horizontally: body[:flip],
        # Mirrored, the sprite's own left is the picture's right.
        source_x: species.frame_w * (body[:flip] ? cut_right : cut_left),
        source_y: species.frame_h * cut_bottom,
        source_w: species.frame_w * shown_w, source_h: species.frame_h * shown_h,
        a: photo[:quality] == :unscharf ? 170 : 255 }
    end.compact
  end
end
