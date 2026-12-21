local map = {
  {1, 1, 1, 1, 1, 1, 1, 1},
  {1, 0, 0, 0, 0, 0, 0, 1},
  {1, 0, 0, 0, 0, 0, 0, 1},
  {1, 0, 0, 0, 0, 0, 0, 1},
  {1, 0, 0, 0, 0, 0, 0, 1},
  {1, 0, 0, 0, 0, 0, 0, 1},
  {1, 0, 0, 0, 0, 0, 0, 1},
  {1, 1, 1, 1, 1, 1, 1, 1},
}
local walls = {}
local player = {x = 96, y = 96, w = 16, h = 16, angle = 0, speed = 150, turnSpeed = 2.5}

local tileSize = 64

local function collides(a , b)
  return a.x < b.x + b.w and
  a.x + a.w > b.x and
  a.y < b.y + b.h and
  a.y + a.h > b.y
end

local function hitsWall(box)
  for _, w in ipairs(walls) do
    if collides(box, w) then
      return true
    end
  end
  return false
end

function love.load()
  for row = 1, #map do
    for col = 1, #map[row] do
      if map[row][col] == 1 then
         table.insert(walls, {
          x = (col - 1) * tileSize,
          y = (row - 1) * tileSize,
          w = tileSize,
          h = tileSize
          })
      end
    end
  end
end

function love.draw()
  --draw map
  for row = 1, #map do
    for col = 1, #map[row] do
      local x = (col - 1) * tileSize
      local y = (row - 1) * tileSize

      --1 is wall 0 is floor/air
      if map[row][col] == 1 then
        love.graphics.setColor(1, 1, 1)
        love.graphics.rectangle("fill", x, y, tileSize -1, tileSize - 1)
      end
    end
  end

  love.graphics.setColor(1, 1, 1)
  love.graphics.rectangle("fill", player.x, player.y, player.w, player.h)

  local px = player.x + player.w / 2
  local py = player.y + player.h / 2
  love.graphics.line(px, py, px + math.cos(player.angle) * 24, py + math.sin(player.angle) * 24)

end

function love.update(dt)
--turn left and right
  if love.keyboard.isDown("a", "left") then
    player.angle = player.angle - player.turnSpeed * dt
  end
  if love.keyboard.isDown("d", "right") then
    player.angle = player.angle + player.turnSpeed * dt
  end

  --foward and sdrawkcab
  local move = 0
  if love.keyboard.isDown("w", "up") then
    move = player.speed * dt
  end
  if love.keyboard.isDown("s", "down") then
    move = -player.speed * dt
  end

  --actualy move foward and backward
  if move ~= 0 then
    local oldX = player.x
    player.x = player.x + math.cos(player.angle) * move
    if hitsWall(player) then
      player.x = oldX
    end

    local oldY = player.y
    player.y = player.y + math.sin(player.angle) * move
    if hitsWall(player) then
      player.y = oldY
    end
  end
end
