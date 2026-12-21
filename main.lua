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

local tileSize = 64

local player = {x = 96, y = 96, w = 16, h = 16, angle = 0, speed = 150, turnSpeed = 2.5}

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

end
