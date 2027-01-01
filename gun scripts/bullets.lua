local bullet = {img = nil, list = {}, trails = {}, sparks = {}, speed = 450, trailLength = 220}

local hit

function bullet.load()
  bullet.img = love.graphics.newImage("sprites/bullet.png")
  bullet.img:setFilter("nearest", "nearest")

  hit = love.audio.newSource("sfx/bullet_hit.wav", "static")
end

function bullet.spawn(x, y, angle)
  table.insert(bullet.list, {
    x = x,
    y = y,
    startX = x,
    startY = y,
    angle = angle
  })
end

function bullet.update(dt, hitsWall)
  for i = #bullet.list, 1, -1 do
    local b = bullet.list[i]
    local moveDist = bullet.speed * dt
    b.x = b.x + math.cos(b.angle) * moveDist
    b.y = b.y + math.sin(b.angle) * moveDist

    -- remove bullet if hits wall
    if hitsWall({x = b.x - 2, y = b.y - 2, w = 4, h = 4}) then
      local traveled = math.sqrt((b.x - b.startX) ^ 2 + (b.y - b.startY) ^ 2)
      local actualTrail = math.min(bullet.trailLength, traveled)
      table.insert(bullet.trails, {
        headX = b.x,
        headY = b.y,
        headDist = traveled,
        tailX = b.x - math.cos(b.angle) * actualTrail,
        tailY = b.y - math.sin(b.angle) * actualTrail,
        tailDist = math.max(0, traveled - actualTrail),
        angle = b.angle,
        timer = 0.25,
        maxTimer = 0.25
      })

      -- sparks
      for s = 1, 6 do
        local sparkAngle = b.angle + math.pi + (math.random() - 0.5) * 2
        local sparkSpeed = math.random(50, 100)
        table.insert(bullet.sparks, {
          x = b.x - math.cos(b.angle) * 3,
          y = b.y - math.sin(b.angle) * 3,
          vx = math.cos(sparkAngle) * sparkSpeed,
          vy = math.sin(sparkAngle) * sparkSpeed,
          z = (math.random() - 0.5) * 20,
          vz = math.random(-100, 100),
          timer = 0.5,
          maxTimer = 0.5,
        })
      end
      hit:clone():play(hit)
      table.remove(bullet.list, i)
    end
  end

  for i = #bullet.trails, 1, -1 do
    local t = bullet.trails[i]
    t.timer = t.timer - dt
    if t.timer <= 0 then
      table.remove(bullet.trails, i)
    end
  end

  for k = #bullet.sparks, 1, -1 do
    local s = bullet.sparks[k]
    s.x = s.x + s.vx * dt
    s.y = s.y + s.vy * dt
    s.z = s.z + s.vz * dt
    s.vz = s.vz - 150 * dt
    s.timer = s.timer - dt
    if s.timer <= 0 then
      table.remove(bullet.sparks, k)
    end
  end
end

-- helper to project wx and wy(3d stuff)
local function projectPoint(wx, wy, travelDist, angle, px, py, dirX, dirY, planeX, planeY)
  local blend = math.max(0, 1 - (travelDist / 90))
  local rightX = -math.sin(angle)
  local rightY = math.cos(angle)

  local visualX = wx + rightX * (2.3 * blend)
  local visualY = wy + rightY * (2.3 * blend)

  local relX = visualX - px
  local relY = visualY - py

  local invDet = 1.0 / (planeX * dirY - dirX * planeY)
  local transformX = invDet * (dirY * relX - dirX * relY)
  local transformY = invDet * (-planeY * relX + planeX * relY) -- adds depth infront camera

  if transformY <= 1 then
    return nil
  end

  local screenX = 400 * (1 + transformX / transformY)
  local screenY = 300 + ((1950 * blend) / transformY)
  return screenX, screenY, transformY
end

function bullet.draw(px, py, dirX, dirY, planeX, planeY, tileSize, zBuffer)
  if not bullet.img then return end
  local imgW, imgH = bullet.img:getDimensions()

  for _, t in ipairs(bullet.trails) do
    local hx, hy, hDepth = projectPoint(t.headX, t.headY, t.headDist, t.angle or 0, px, py, dirX, dirY, planeX, planeY)
    local tx, ty, tDepth = projectPoint(t.tailX, t.tailY, t.tailDist, t.angle or 0, px, py, dirX, dirY, planeX, planeY)
    if hx and tx and hDepth > 4 and tDepth > 4 then
      local alpha = t.timer / t.maxTimer
      local thickness = math.max(1.5, math.min(5, (tileSize * 24) / hDepth))
      love.graphics.setLineWidth(thickness)
      love.graphics.setColor(0.95, 0.08, 0.08, alpha * 0.85)
      love.graphics.line(tx, ty, hx, hy)
      love.graphics.setLineWidth(1)
    end
  end

  for _, s in ipairs(bullet.sparks) do
    local sx, sy, sDepth = projectPoint(s.x, s.y, 999, 0, px, py, dirX, dirY, planeX, planeY)
    if sx and sDepth > 4 then
      local rayIdx = math.floor(sx)
      if rayIdx >= 0 and rayIdx < #zBuffer and sDepth < zBuffer[rayIdx] + 5 then
        local alpha = s.timer / s.maxTimer
        local sparkSize = math.max(2, (tileSize * 10) / sDepth)
        local screenY = 300 - (s.z * 400 / sDepth)
        love.graphics.setColor(0.95, 0.08, 0.08, alpha)
        love.graphics.rectangle("fill", sx - sparkSize / 2, screenY - sparkSize / 2, sparkSize, sparkSize)
      end
    end
  end

  for _, b in ipairs(bullet.list) do
    local traveled = math.sqrt((b.x - b.startX) ^ 2 + (b.y - b.startY) ^ 2)
    local headX, headY, headDepth = projectPoint(b.x, b.y, traveled, b.angle, px, py, dirX, dirY, planeX, planeY)

    if headX and headDepth > 4 then
      -- check zbuffer so bullets draw in walls
      local rayIdx = math.floor(headX)
      if rayIdx >= 0 and rayIdx < #zBuffer and headDepth < zBuffer[rayIdx] then
        -- calculate trail point behind bullet
        local actualTrail = math.min(bullet.trailLength, traveled)
        local tailWorldX = b.x - math.cos(b.angle) * actualTrail
        local tailWorldY = b.y - math.sin(b.angle) * actualTrail
        local tailTraveled = math.max(0, traveled - actualTrail)

        local tailX, tailY, tailDepth = projectPoint(tailWorldX, tailWorldY, tailTraveled, b.angle, px, py, dirX, dirY, planeX, planeY)

        -- draw red trail
        if tailX and tailDepth > 4 then
          local lineThickness = math.max(1.5, math.min(5, (tileSize * 24) / headDepth))
          love.graphics.setLineWidth(lineThickness)
          love.graphics.setColor(0.95, 0.08, 0.08, 0.9)
          love.graphics.line(tailX, tailY, headX, headY)
          love.graphics.setLineWidth(1)
        end

        -- draw bullet
        local spriteSize = (tileSize * 22) / headDepth
        local scale = spriteSize / imgW
        love.graphics.setColor(1, 1, 1)
        love.graphics.draw(bullet.img, headX - (imgW * scale) / 2, headY - (imgH * scale) / 2, 0, scale, scale)
      end
    end
  end
end

return bullet
