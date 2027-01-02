local worldGuns = {
  list = {},
  sprites = {}
}

local bounce

function worldGuns.load()
  love.graphics.setDefaultFilter("nearest", "nearest")
  worldGuns.sprites.pistol = love.graphics.newImage("sprites/guns/throw and on ground/pistol_ground.png")

  bounce = love.audio.newSource("sfx/bounce.wav", "static")
end

--spawns the gun :)
function worldGuns.spawn(gunType, x, y, angle, ammo, isThrown)
  local speed = isThrown and 300 or 0
  table.insert(worldGuns.list, {
    type = gunType,
    x = x,
    y = y,
    vx = math.cos(angle or 0) * speed,
    vy = math.sin(angle or 0) * speed,
    z = isThrown and 0 or -20,
    vz = isThrown and 40 or 0,
    spin = 0,
    isThrown = isThrown or false,
    ammo = ammo or 4
  })
end

function worldGuns.update(dt, hitsWall)
  for i = #worldGuns.list, 1, -1 do
    local g = worldGuns.list[i]

    if g.isThrown then
      local nextX = g.x + g.vx * dt
      local nextY = g.y + g.vy * dt

      --stop if hits wall
      if hitsWall({x = nextX - 4, y = g.y - 4, w = 8, h = 8}) then
        g.vx = -g.vx * 0.5 -- bounce off of wall
        bounce:clone():play(bounce)
      else
        g.x = nextX
      end

      if hitsWall({x = g.x - 4, y = nextY - 4, w = 8, h = 8}) then
        g.vy = -g.vy * 0.5
        bounce:clone():play(bounce)
      else
        g.y = nextY
      end

      --gravity and spin when in the air
      g.z = g.z + g.vz * dt
      g.vz = g.vz - 200 * dt
      g.spin = g.spin + 15 * dt

      --land on floor
      if g.z <= -20 then
        g.z = -20
        g.vz = 0
        g.vx = g.vx * 0.80
        g.vy = g.vy * 0.80
        if math.abs(g.vx) < 10 and math.abs(g.vy) < 10 then
          g.vx = 0
          g.vy = 0
          g.spin = 0
          g.isThrown = false
        end
      end
    end
  end
end

--closest gun to player
function worldGuns.tryPickup(px, py, pickupRadius)
  local closestIdx = nil
  local closestDist = pickupRadius or 48

  for i, g in ipairs(worldGuns.list) do
    local dist = math.sqrt((g.x - px) ^ 2 + (g.y - py) ^ 2)
    if dist <= closestDist then
      closestDist = dist
      closestIdx = i
    end
  end
  if closestIdx then
    return table.remove(worldGuns.list, closestIdx)
  end
  return nil
end

function worldGuns.canPickup(px, py, pickupRadius)
  local closestDist = pickupRadius or 48

  for _, g in ipairs(worldGuns.list) do
    local dist = math.sqrt((g.x - px) ^ 2 + (g.y - py) ^ 2)
    if dist <= closestDist then
      return g
    end
  end
  return nil
end

function worldGuns.draw(px, py, dirX, dirY, planeX, planeY, tileSize, zBuffer)
  --sort farthest to nearest
  table.sort(worldGuns.list, function(a, b)
    local distA = (a.x - px) ^ 2 + (a.y - py) ^ 2
    local distB = (b.x - px) ^ 2 + (b.y - py) ^ 2
    return distA > distB
  end)

  local invDet = 1.0 / (planeX * dirY - dirX * planeY)

  for _, g in ipairs(worldGuns.list) do
    local img = worldGuns.sprites[g.type]
    if img then
      local relX = g.x - px
      local relY = g.y - py

      local transformX = invDet * (dirY * relX - dirX * relY)
      local transformY = invDet * (-planeY * relX + planeX * relY)

      if transformY > 4 then
        local screenX = 400 * (1 + transformX / transformY)
        local screenY = 300 - (g.z * 400 / transformY)

        local imgW, imgH = img:getDimensions()
        local spriteSize = (tileSize * 52) / transformY
        local scale = spriteSize / imgW

        --check zbuffer
        local rayIdx = math.floor(screenX)
        if rayIdx >= 0 and rayIdx < #zBuffer and transformY < zBuffer[rayIdx] then
          love.graphics.setColor(1, 1, 1, 1)
          love.graphics.draw(img, screenX, screenY, g.spin, scale, scale, imgW / 2, imgH / 2)
        end
      end
    end
  end
end

return worldGuns
