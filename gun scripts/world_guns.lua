local worldGuns = {
  list = {},
  sprites = {}
}

function worldGuns.load()
  love.graphics.setDefaultFilter("nearest", "nearest")
  worldGuns.sprites.pistol = love.graphics.newImage("sprites/guns/throw and on ground/pistol_ground.png")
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
    vz = isThrown and 40, 0,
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
      else
        g.x = nextX
      end

      if hitsWall({x = g.x - 4, y = nextY - 4, w = 8, h = 8}) then
        g.vy = -g.vy * 0.5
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
  return
end
