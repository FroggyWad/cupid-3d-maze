--guns
local pistol = require("gun scripts.pistol")
local bullet = require("gun scripts.bullets")
local worldGuns = require("gun scripts.world_guns")
local zBuffer = {}

local map = {
  {1, 1, 1, 1, 1, 1, 1, 1},--1: wall, 0:air, 2:pistol, 3:shotgun, 4:basis enemy, 5:pistol enemy, 6:shotgun enemy
  {1, 0, 1, 0, 0, 1, 0, 1},
  {1, 2, 1, 0, 0, 1, 0, 1},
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

local crossHair
local shake = 0

local scanlines

--sounds
local music
local sounds = {}

--no ammo stuff
local noAmmoTimer = 0
local noAmmoMax = 0.3

--fonts/text
local bigNoFont
local bigAmmoFont
local pickupFont
local defaultFont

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

local function play(sound)
  sound:stop()
  sound:play()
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

  --shoot
  if key == "x" or key == "k" then
    local px = player.x + player.w / 2
    local py = player.y + player.h / 2
    local result = pistol.shoot(px, py, player.angle, bullet)
    if result == "fired" then
      shake = 0.15
      play(sounds.shoot)
    elseif result == "empty" then
      noAmmoTimer = noAmmoMax
      play(sounds.no_ammo)
    end
  end

  if key == "l" or key == "c" then
    local px = player.x + player.w / 2
    local py = player.y + player.h / 2

    if pistol.equipped then
      --throw pistol
      local spawnX = px + math.cos(player.angle) * 16
      local spawnY = py + math.sin(player.angle) * 16
      worldGuns.spawn("pistol", spawnX, spawnY, player.angle, pistol.ammo, true)
      pistol.equipped = false
      play(sounds.throw)
    else
      --grab nearby pistol
      local picked = worldGuns.tryPickup(px, py, 40)
      if picked and picked.type == "pistol" then
        pistol.equipped = true
        pistol.ammo = picked.ammo
        pistol.shootTimer = 0
        play(sounds.grab)
      end
    end
  end

end

function love.load()
  pistol.load()
  bullet.load()
  worldGuns.load()

  love.graphics.setDefaultFilter("nearest", "nearest")
  wallImg = love.graphics.newImage("sprites/wallpaper.png")

  crossHair = love.graphics.newImage("sprites/crosshair.png")

  --sounds
  sounds.shoot = love.audio.newSource("sfx/shoot.wav", "static")
  sounds.no_ammo = love.audio.newSource("sfx/no_ammo.wav", "static")
  sounds.throw = love.audio.newSource("sfx/throw.wav", "static")
  sounds.grab = love.audio.newSource("sfx/grab.wav", "static")

  music = love.audio.newSource("sfx/ambient_sound.mp3", "stream")
  music:setLooping(true)
  music:setVolume(2.5)
  music:play()

  --fonts
  defaultFont = love.graphics.getFont()
  pickupFont = love.graphics.newFont(28)

  bigNoFont = love.graphics.newFont(260)
  bigAmmoFont = love.graphics.newFont(115)

  --shader
  scanlines = love.graphics.newShader([[
    vec4 effect(vec4 color, Image tex, vec2 uv, vec2 screen) {
        vec4 c = Texel(tex, uv);
        c.rgb *= 0.88 + 0.12 * sin(screen.y * 2.0);
        return c * color;
    }
]])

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
      elseif map[row][col] == 2 then
        local gx = (col - 0.5) * tileSize
        local gy = (row - 0.5) * tileSize
        worldGuns.spawn("pistol", gx, gy, 0, 4, false)
        map[row][col] = 0
      end
    end
  end
end

function love.draw()
  love.graphics.setShader(scanlines)
  love.graphics.push()
  --screen shake
  if shake > 0 then
    love.graphics.translate(math.random(-4, 4), math.random(-4, 4))
  end

  --raycasts and walls
  local px = player.x + player.w / 2
  local py = player.y + player.h / 2
  local stripWidth = 800 / numRays

  local dirX = math.cos(player.angle)
  local dirY = math.sin(player.angle)
  local planeScale = math.tan(fov / 2)
  local planeX = -dirY * planeScale
  local planeY = dirX * planeScale

  --ceiling
  love.graphics.setColor(0.84, 0.85, 0.87)
  love.graphics.rectangle("fill", -10, -10, 820, 310)
  --floor
  love.graphics.setColor(0.96, 0.96, 0.97)
  love.graphics.rectangle("fill", -10, 300, 820, 310)

  local prevHitSide = nil
  local prevDist = nil


  for i = 0, numRays - 1 do
    local cameraX = 2 * (i / (numRays - 1)) - 1
    local rayAngle = math.atan2(dirY + planeY * cameraX, dirX + planeX * cameraX)
    local dist, hitSide, wallX = castRay(rayAngle)

    if dist < 1 then
      dist = 1
    end

    zBuffer[i] = dist


    local wallHeight = (tileSize * 500) / dist
    local wallTop = 300 - (wallHeight / 2)
    local wallBottom = 300 + (wallHeight / 2)

    local isCorner = prevHitSide and (hitSide ~= prevHitSide or math.abs(dist - prevDist) > 20)

    if isCorner then
      love.graphics.setColor(0.54, 0.6, 0.7)
    elseif hitSide == "y" then
      love.graphics.setColor(0.78, 0.8, 0.83)
    else
      love.graphics.setColor(0.89, 0.90, 0.92)
    end

    prevHitSide = hitSide
    prevDist = dist

    local texX = math.floor(wallX * 64)
    if texX < 0 then texX = 0 end
    if texX > 63 then texX = 63 end

    love.graphics.draw(wallImg, wallQuads[texX], i * stripWidth, wallTop, 0, stripWidth, wallHeight / 64)

    love.graphics.setColor(0.55, 0.6, 0.7)
    love.graphics.rectangle("fill", i * stripWidth, wallTop, stripWidth + 0.5, 1.5)
    love.graphics.rectangle("fill", i * stripWidth, wallBottom - 1.5, stripWidth + 0.5, 1.5)
  end

  worldGuns.draw(px, py, dirX, dirY, planeX, planeY, tileSize, zBuffer)
  bullet.draw(px, py, dirX, dirY, planeX, planeY, tileSize, zBuffer)
  love.graphics.pop()

  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(crossHair, 400 - crossHair:getWidth() / 2, 300 - crossHair:getHeight() / 2, 0)

  pistol.draw()

  --pickup text
  if not pistol.equipped then
    local nearGun = worldGuns.canPickup(px, py, 40)
    if nearGun then
      local boxW = 150
      local boxX = (800 - boxW) / 2
      local boxY = 445
      local boxH = 52
      local textY = boxY + (boxH - pickupFont:getHeight()) / 2
      local promptText = "PICK UP"

      --
      love.graphics.setColor(0.55, 0.85, 0.95, 0.3)
      love.graphics.rectangle("fill", boxX, boxY, boxW, boxH)

      --glow
      love.graphics.setFont(pickupFont)
      love.graphics.setColor(0.3, 0.85, 1, 0.4)
      for ox = -2, 2, 2 do
        for oy = -2, 2, 2 do
          if ox ~= 0 or oy ~= 0 then
            love.graphics.printf(promptText, ox, textY + oy, 800, "center")
          end
        end
      end

      --text
      love.graphics.setColor(1, 1, 1, 0.95)
      love.graphics.printf(promptText, 0, textY, 800, "center")
      love.graphics.setFont(defaultFont)
    end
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

  -- NO AMMO text
  if noAmmoTimer > 0 then
    local alpha = (noAmmoTimer / noAmmoMax) * 0.9

    -- blue bg
    love.graphics.setColor(0.55, 0.85, 0.95, alpha * 0.35)
    love.graphics.rectangle("fill", 0, 105, 800, 225)  -- NO box
    love.graphics.rectangle("fill", 0, 355, 800, 120) -- AMMO box

    -- glow
    love.graphics.setFont(bigNoFont)
    love.graphics.setColor(0.3, 0.85, 1, alpha * 0.35)
    for ox = -4, 4, 4 do
      for oy = -4, 4, 4 do
        if ox ~= 0 or oy ~= 0 then
          love.graphics.printf("NO", ox, 34 + oy, 800, "center")
        end
      end
    end

    love.graphics.setFont(bigAmmoFont)
    for ox = -3, 3, 3 do
      for oy = -3, 3, 3 do
        if ox ~= 0 or oy ~= 0 then
          love.graphics.printf("AMMO", ox, 347 + oy, 800, "center")
        end
      end
    end

    -- main white text
    love.graphics.setFont(bigNoFont)
    love.graphics.setColor(1, 1, 1, alpha)
    love.graphics.printf("NO", 0, 34, 800, "center")

    love.graphics.setFont(bigAmmoFont)
    love.graphics.printf("AMMO", 0, 347, 800, "center")

    love.graphics.setFont(defaultFont)
  end


  love.graphics.setShader()
end

function love.update(dt)
  if shake > 0 then
    shake = math.max(0, shake - dt)
  end

  if noAmmoTimer > 0 then
    noAmmoTimer = math.max(0, noAmmoTimer - dt)
  end

  local move = 0
  local strafe = 0
  local isStrafing = love.keyboard.isDown("z", "j")

  --foward and sdrawkcab
  if love.keyboard.isDown("w", "up") then
    move = move + 1
  end
  if love.keyboard.isDown("s", "down") then
    move = move - 1
  end

  --strafing
  if isStrafing then
    if love.keyboard.isDown("a", "left") then
      strafe = strafe - 1
    end
    if love.keyboard.isDown("d", "right") then
      strafe = strafe + 1
    end
  else
    --normal turning
    if love.keyboard.isDown("a", "left") then
      player.angle = player.angle - player.turnSpeed * dt
    end
    if love.keyboard.isDown("d", "right") then
      player.angle = player.angle + player.turnSpeed * dt
    end
  end

  local forwardX = math.cos(player.angle)
  local forwardY = math.sin(player.angle)
  local rightX = -forwardY
  local rightY = forwardX

  local dx = (forwardX * move + rightX * strafe) * player.speed * dt
  local dy = (forwardY * move + rightY * strafe) * player.speed * dt

  --normalize diagonal speed
  if move ~= 0 and strafe ~= 0 then
    dx = dx * 0.7071
    dy = dy * 0.7071
  end

  --collisions
  if not hitsWall({x = player.x + dx, y = player.y, w = player.w, h = player.h}) then
    player.x = player.x + dx
  end
  if not hitsWall({x = player.x, y = player.y + dy, w = player.w, h = player.h}) then
    player.y = player.y + dy
  end

  local isMoving = (move ~= 0 or strafe ~= 0)
  pistol.update(dt, isMoving)

  bullet.update(dt, hitsWall)
  worldGuns.update(dt, hitsWall)
end

