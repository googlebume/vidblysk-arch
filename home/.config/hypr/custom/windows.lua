-- Згорнуті вікна живуть у прихованому робочому просторі. Туди їх відправляють жовті кнопки
-- (через оболонку: modules/ii/minimize/Minimize.qml), а повертається вікно, щойно його викликають (Dock, посилання з іншої програми), у відкритий робочий простір.
local MINIMIZED = "special:minimized"

hl.on("window.active", function(window)
    if not window or not window.workspace or window.workspace.name ~= MINIMIZED then return end
    local target = hl.get_active_workspace()
    if not target then return end
    hl.dispatch(hl.dsp.window.move({ window = "address:" .. window.address, workspace = tostring(target.id), follow = false }))
    local special = hl.get_active_special_workspace()
    if special and special.name == MINIMIZED then hl.dispatch(hl.dsp.workspace.toggle_special("minimized")) end
    hl.dispatch(hl.dsp.focus({ window = "address:" .. window.address }))
end)
