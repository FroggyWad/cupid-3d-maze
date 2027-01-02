local pistol = {equipped = false, img = nil, x = 460, y = 384, scale = 4, bobTimer = 0, bobX = 0, bobY = 0, shootTimer = 0, coolDown = 1, flashTimer = 0, flashDuration = 0.20, flashScale = 16, ammo = 4}

function pistol.load()
  pistol.img = love.graphics.newImage("sprites/guns/pistol.png")
  pistol.img:setFilter("nearest", "nearest")

  pistol.flashImg = love.graphics.newImage("sprites/muzzle_flash.png")
  pistol.flashImg:setFilter("nearest", "nearest")
end

function pistol.shoot(px, py, angle, bullet)
  if not pistol.equipped then
    return false
  end

  if pistol.shootTimer <= 0 then
    if pistol.ammo > 0 then
      pistol.shootTimer = pistol.coolDown
      pistol.flashTimer = pistol.flashDuration
      pistol.flashScale = 12 * (math.random(90, 115) / 100)
      pistol.ammo = pistol.ammo - 1

      local spawnX = px + math.cos(angle) * 14
      local spawnY = py + math.sin(angle) * 14
      bullet.spawn(spawnX, spawnY, angle)
      return "fired"
    else
      pistol.shootTimer = 1
      return "empty"
    end
  end
  return false
end

function pistol.update(dt, isMoving)
  if not pistol.equipped then
    return
  end

  if isMoving then
    pistol.bobTimer = pistol.bobTimer + dt * 9
    pistol.bobX = math.cos(pistol.bobTimer) * 8
    pistol.bobY = math.abs(math.sin(pistol.bobTimer)) * 8
  else
    pistol.bobX = pistol.bobX * 0.80
    pistol.bobY = pistol.bobY * 0.80
  end

  if pistol.shootTimer > 0 then
    pistol.shootTimer = math.max(0, pistol.shootTimer - dt)
  end

  if pistol.flashTimer > 0 then
    pistol.flashTimer = math.max(0, pistol.flashTimer - dt)
  end
end

function pistol.draw()
  if not pistol.img or not pistol.equipped then
    return
  end

  local imgW, imgH = pistol.img:getDimensions()
  local recoilProgress = pistol.shootTimer / pistol.coolDown
  local kick = recoilProgress * 15
  local tilt = recoilProgress * 0.2

  local drawX = pistol.x + pistol.bobX + (kick * 0.5) + (imgW * pistol.scale)
  local drawY = pistol.y + pistol.bobY - (kick * 0.4) + (imgH * pistol.scale)

  if pistol.flashTimer > 0 and pistol.flashImg then
    local flashW, flashH = pistol.flashImg:getDimensions()
    local tipOffsetX = -imgW * pistol.scale * 0.75
    local tipOffsetY = -imgH * pistol.scale * 0.75

    local flashX = drawX + (tipOffsetX * math.cos(tilt) - tipOffsetY * math.sin(tilt))
    local flashY = drawY + (tipOffsetX * math.sin(tilt) + tipOffsetY * math.cos(tilt))

    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(pistol.flashImg, flashX, flashY, tilt, pistol.flashScale, flashScale, flashW / 2, flashH / 2)
  end

  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(pistol.img, drawX, drawY, tilt, pistol.scale, pistol.scale, imgW, imgH)

end

return pistol
