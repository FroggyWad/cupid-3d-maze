local map = {
  {1, 1, 1, 1, 1, 1, 1, 1},
  {1, 0, 1, 0, 0, 1, 0, 1},
  {1, 0, 1, 0, 0, 1, 0, 1},
  {1, 0, 0, 0, 0, 0, 0, 1},
  {1, 0, 1, 0, 0, 1, 0, 1},
  {1, 0, 0, 1, 1, 0, 0, 1},
  {1, 0, 0, 0, 0, 0, 0, 1},
  {1, 1, 1, 1, 1, 1, 1, 1},
}
local walls = {}
local player = {x = 96, y = 96, w = 16, h = 16, angle = 0, speed = 150, turnSpeed = 2.5}
local fov = math.rad(60)
local numRays = 60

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

local function castRay(rayAngle)
  local rayX = player.x + player.w / 2
  local rayY = player.y + player.h / 2
  local step = 1

  while true do
    rayX = rayX + math.cos(rayAngle) * step
    rayY = rayY + math.sin(rayAngle) * step

    local col = math.floor(rayX / tileSize) + 1
    local row = math.floor(rayY / tileSize) + 1

    if row < 1 or row > #map or col < 1 or col > #map[1] then
      break
    end

    if map[row][col] == 1 then
      break
    end
  end
  return rayX, rayY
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
        love.graphics.rectangle("fill", x, y, tileSize - 1, tileSize - 1)
      end
    end
  end

  love.graphics.setColor(1, 1, 1)
  love.graphics.rectangle("fill", player.x, player.y, player.w, player.h)

  local px = player.x + player.w / 2
  local py = player.y + player.h / 2

  for i = 0, numRays - 1 do
    local rayAngle = (player.angle - fov / 2) + (i / (numRays - 1)) * fov
    local hitX, hitY = castRay(rayAngle)

    love.graphics.setColor(1, 0, 0)
    love.graphics.line(px, py, hitX, hitY)
  end
  love.graphics.setColor(1, 1, 1)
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
