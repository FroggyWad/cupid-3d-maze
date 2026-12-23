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
local player = {x = 96, y = 96, w = 16, h = 16, angle = 90, speed = 150, turnSpeed = 1.5}
local fov = math.rad(60)
local numRays = 800
local showMiniMap = false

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
  local hitSide = "x"

  local stepX = math.cos(rayAngle) * step
  local stepY = math.sin(rayAngle) * step

  while true do
    rayX = rayX + stepX
    local col = math.floor(rayX / tileSize) + 1
    local row = math.floor(rayY / tileSize) + 1

    if row < 1 or row > #map or col < 1 or col > #map[1] or map[row][col] == 1 then
      hitSide = "x"

      while row >= 1 and row <= #map and col >= 1 and col <= #map[1] and map[row][col] == 1 do
        rayX = rayX - stepX * 0.1
        rayY = rayY - stepY * 0.1
        col = math.floor(rayX / tileSize) + 1
        row = math.floor(rayY / tileSize) + 1
      end
      break
    end

    rayY = rayY + stepY
    col = math.floor(rayX / tileSize) + 1
    row = math.floor(rayY / tileSize) + 1

    if row < 1 or row > #map or col < 1 or col > #map[1] or map[row][col] == 1 then
      hitSide = "y"

      while row >= 1 and row <= #map and col >= 1 and col <= #map[1] and map[row][col] == 1 do
        rayX = rayX - stepX * 0.1
        rayY = rayY - stepY * 0.1
        col = math.floor(rayX / tileSize) + 1
        row = math.floor(rayY / tileSize) + 1
      end
      break
    end

  end
  return rayX, rayY, hitSide
end

function love.keypressed(key, scancode, isrepeat)
  if key == "m" then
    showMinimap = not showMinimap
  end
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
  --raycasts and walls
  local px = player.x + player.w / 2
  local py = player.y + player.h / 2
  local stripWidth = 800 / numRays

  --floor and ceiling
  love.graphics.setColor(0.05, 0.05, 0.08)
  love.graphics.rectangle("fill", 0, 0, 800, 300)

  love.graphics.setColor(0.15, 0.15, 0.18)
  love.graphics.rectangle("fill", 0, 300, 800, 300)

  for i = 0, numRays - 1 do
    local rayAngle = (player.angle - fov / 2) + (i / (numRays - 1)) * fov
    local hitX, hitY = castRay(rayAngle)

    local rawDist = math.sqrt((hitX - px) ^ 2 + (hitY - py) ^ 2)
    local dist = rawDist * math.cos(rayAngle - player.angle)

    if dist < 1 then
      dist = 1
    end

    --sade walls
    local shade = 1 - (dist / 520)
    if shade < 0.1 then
      shade = 0.1
    end

    if hitSide == "y" then
      shade = shade * 0.75
    end

    local wallHeight = (tileSize * 500) / dist
    local wallTop = 300 - (wallHeight / 2)

    love.graphics.setColor(shade, shade, shade)
    love.graphics.rectangle("fill", i * stripWidth, wallTop, stripWidth + 1, wallHeight)

  end

  if showMinimap == true then
    local miniScale =  0.25
    local miniTile = tileSize * miniScale

    --mini map bg
    love.graphics.setColor(0, 0, 0, 0.7)
    love.graphics.rectangle("fill", 10, 10, #map[1] * miniTile + 8, #map * miniTile + 8)

    --mini map walls
    for row = 1, #map do
      for col = 1, #map[row] do
        if map[row][col] == 1 then
          love.graphics.setColor(1, 1, 1)
          love.graphics.rectangle("fill", 14 + (col - 1) * miniTile, 14 + (row - 1) * miniTile, miniTile - 1, miniTile - 1)
        end
      end
    end
    --mini map player
    local mx = 14 + (player.x + player.w / 2) * miniScale
    local my = 14 + (player.y + player.h / 2) * miniScale
    love.graphics.setColor(1, 0, 0)
    love.graphics.circle("fill", mx, my, 3)
  end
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
