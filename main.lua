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
local player = {x = 96, y = 96, w = 16, h = 16, angle = 90, speed = 150, turnSpeed = 2.5}
local fov = math.rad(60)
local numRays = 800
local showMiniMap = false

local wallImg
local wallQuads = {}

local floorImg
local floorPixels = {}
local floorBatch
local floorStep = 2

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
  local posX = (player.x + player.w / 2) / tileSize
  local posY = (player.y + player.h / 2) / tileSize

  local rayDirX = math.cos(rayAngle)
  local rayDirY = math.sin(rayAngle)

  --current square
  local mapX = math.floor(posX) + 1
  local mapY = math.floor(posY) + 1 --its 10:22pm and im doing this, help me

  --distance ray travels
  local deltaDistX = (rayDirX == 0) and 1e30 or math.abs(1 / rayDirX)--remeber future self that 1e30 is just a really high number
  local deltaDistY = (rayDirY == 0) and 1e30 or math.abs(1 / rayDirY)

  local stepX, sideDistX
  local stepY, sideDistY

  if rayDirX < 0 then
    stepX = -1
    sideDistX = (posX - math.floor(posX)) * deltaDistX
  else
    stepX = 1
    sideDistX = (math.floor(posX) + 1.0 - posX) * deltaDistX
  end

  if rayDirY < 0 then
    stepY = -1
    sideDistY = (posY - math.floor(posY)) * deltaDistY
  else
    stepY = 1
    sideDistY = (math.floor(posY) + 1.0 - posY) * deltaDistY
  end

  local hitSide = "x"
  --go from grid line to grid line until wall
  while true do
    if sideDistX < sideDistY then
      sideDistX = sideDistX + deltaDistX
      mapX = mapX + stepX
      hitSide = "x"
    else
      sideDistY = sideDistY + deltaDistY
      mapY = mapY + stepY
      hitSide = "y"
    end

    if mapY < 1 or mapY > #map or mapX < 1 or mapX > #map[1] or map[mapY][mapX] == 1 then
      break
    end
  end

  -- exact perp dist
  local perpDist
  if hitSide == "x" then
    perpDist = (sideDistX - deltaDistX) * tileSize
  else
    perpDist = (sideDistY - deltaDistY) * tileSize
  end

  --calcs hit pos on wall
  local wallX
  if hitSide == "x" then
    wallX = posY + (perpDist / tileSize) * rayDirY
  else
    wallX = posX + (perpDist / tileSize) * rayDirX
  end
  wallX = wallX - math.floor(wallX)

  return perpDist, hitSide, wallX
end

function love.keypressed(key, scancode, isrepeat)
  if key == "m" then
    showMinimap = not showMinimap
  end
end

function love.load()
  love.graphics.setDefaultFilter("linear", "linear")
  wallImg = love.graphics.newImage("sprites/wallpaper.png")
  floorImg = love.graphics.newImage("sprites/floor.png")
  floorBatch = love.graphics.newSpriteBatch(floorImg, 12000)

  for ty = 0, 63 do
    floorPixels[ty] = {}
    for tx = 0, 63 do
      floorPixels[ty][tx] = love.graphics.newQuad(tx, ty, 1, 1, 64, 64)
    end
  end


  for x = 0, 63 do
    wallQuads[x] = love.graphics.newQuad(x, 0, 1, 64, 64, 64)
  end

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
  local wallBottom = {}

  local dirX = math.cos(player.angle)
  local dirY = math.sin(player.angle)
  local planeScale = math.tan(fov / 2)
  local planeX = -dirY * planeScale
  local planeY = dirX * planeScale

  --ceiling
  love.graphics.setColor(0.14, 0.11, 0.10)
  love.graphics.rectangle("fill", 0, 0, 800, 300)

  for i = 0, numRays - 1 do
    local cameraX = 2 * (i / (numRays - 1)) - 1
    local rayAngle = math.atan2(dirY + planeY * cameraX, dirX + planeX * cameraX)
    local dist, hitSide, wallX = castRay(rayAngle)

    if dist < 1 then
      dist = 1
    end

    --sade walls
    local shade = 1.15 - (dist / 850)
    if shade > 1 then
      shade = 1
    end
    if shade < 0.28 then
      shade = 0.28
    end

    if hitSide == "y" then
      shade = shade * 0.85
    end

    local wallHeight = (tileSize * 500) / dist
    local wallTop = 300 - (wallHeight / 2)
    wallBottom[i] = wallTop + wallHeight

    local texX = math.floor(wallX * 64)
    if texX < 0 then texX = 0 end
    if texX > 63 then texX = 63 end

    love.graphics.setColor(shade, shade * 0.94, shade * 0.86)
    love.graphics.draw(wallImg, wallQuads[texX], i * stripWidth, wallTop, 0, stripWidth, (wallHeight + 2) / 64)
  end
  --floor
  floorBatch:clear()
  local floor = math.floor

  local rayDirX0 = dirX - planeX
  local rayDirY0 = dirY - planeY
  local rayDirX1 = dirX + planeX
  local rayDirY1 = dirY + planeY

  local posX = (player.x + player.w / 2) / tileSize
  local posY = (player.y + player.h / 2) / tileSize
  local cols = 800 / floorStep

  for y = 302, 598, floorStep do
    local rowDist = (250 * tileSize) / (y - 300)
    local distTiles = rowDist / tileSize

    local floorStepX = (rowDist / tileSize) * (rayDirX1 - rayDirX0) / (800 / floorStep)
    local floorStepY = (rowDist / tileSize) * (rayDirY1 - rayDirY0) / (800 / floorStep)

    local floorX = posX + (rowDist / tileSize) * rayDirX0
    local floorY = posY + (rowDist / tileSize) * rayDirY0

    local shade = 1.15 - (rowDist / 850)
    if shade > 1 then shade = 1 end
    if shade < 0.25 then shade = 0.25 end
    floorBatch:setColor(shade, shade * 0.94, shade * 0.86)

    for x = 0, 796, floorStep do
      if y >= (wallBottom[x] or 300) then
        local tx = floor((floorX % 1) * 64)
        local ty = floor((floorY % 1) * 64)
        floorBatch:add(floorPixels[ty][tx], x, y, 0, floorStep, floorStep)
      end

      floorX = floorX + floorStepX
      floorY = floorY + floorStepY
    end
  end

  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(floorBatch)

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
