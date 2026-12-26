local pistol = {img = nil, x = 460, y = 354, scale = 4, bobTimer = 0, bobX = 0, bobY = 0, shootTimer = 0, coolDown = 0.25, ammo = 400}

function pistol.load()
  pistol.img = love.graphics.newImage("sprites/guns/pistol.png")
  pistol.img:setFilter("nearest", "nearest")
end

function pistol.shoot(px, py, angle, bullet)
  if pistol.shootTimer <= 0 and pistol.ammo > 0 then
    pistol.shootTimer = pistol.coolDown
    pistol.ammo = pistol.ammo - 1

    local spawnX = px + math.cos(angle) * 14
    local spawnY = py + math.sin(angle) * 14
    bullet.spawn(spawnX, spawnY, angle)
  end
end

function pistol.update(dt, isMoving)
  if isMoving then
    pistol.bobTimer = pistol.bobTimer + dt * 9
    pistol.bobX = math.cos(pistol.bobTimer) * 8
    pistol.bobY = math.abs(math.sin(pistol.bobTimer)) * 8
  else
    pistol.bobX = pistol.bobX * 0.80
    pistol.bobY = pistol.bobY * 0.80
  end

  if pistol.shootTimer > 0 then
    pistol.shootTimer = pistol.shootTimer - dt
    if pistol.shootTimer < 0 then
      pistol.shootTimer = 0
    end
  end
end

function pistol.draw()
  if not pistol.img then return end

  local kick = (pistol.shootTimer / pistol.coolDown) * 24
  local drawX = pistol.x + pistol.bobX + (kick * 0.35)
  local drawY = pistol.y + pistol.bobY + kick

  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(pistol.img, pistol.x + pistol.bobX, pistol.y + pistol.bobY, 0, pistol.scale, pistol.scale)
end

return pistol
