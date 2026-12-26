local pistol = {img = nil, x = 460, y = 354, scale = 4, bobTimer = 0, bobX = 0, bobY = 0}

function pistol.load()
  pistol.img = love.graphics.newImage("sprites/guns/pistol.png")
  pistol.img:setFilter("nearest", "nearest")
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
end

function pistol.draw()
  if not pistol.img then return end

  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(pistol.img, pistol.x + pistol.bobX, pistol.y + pistol.bobY, 0, pistol.scale, pistol.scale)
end

return pistol
