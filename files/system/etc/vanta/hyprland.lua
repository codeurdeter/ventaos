hl.monitor({output = "", mode = "preferred", position = "auto", scale = 1})
hl.config({
    general = { gaps_in = 0, gaps_out = 0, border_size = 0, layout = "dwindle" },
    decoration = { rounding = 0, blur = {enabled = false}, shadow = {enabled = false} },
    animations = {enabled = false},
    misc = {vfr = true, disable_hyprland_logo = true, force_default_wallpaper = 0, background_color = "rgb(0b0b0e)"},
    input = {kb_layout = "fr", touchpad = {tap_to_click = true, natural_scroll = true, disable_while_typing = true}},
})
hl.window_rule({name="vanta-chrome", match={class="^(google-chrome|google-chrome-stable)$", initial_title=".*Google Chrome.*"}, tile=true, fullscreen_state="0 2", sync_fullscreen=false})
hl.window_rule({name="vanta-dialogs",match={initial_title="^(Open File|Save File|Ouvrir|Enregistrer.*|Sign in.*)$"},float=true,center=true})
local function exec(key,command) hl.bind(key,hl.dsp.exec_cmd(command)) end
hl.on("hyprland.start",function() hl.exec_cmd("vanta-session-start") end)
exec("SUPER + B","vanta-bar toggle")
exec("SUPER + L","vanta-bar url")
exec("SUPER + N","vanta-bar night")
exec("SUPER + Return","vanta-foot")
hl.bind("SUPER + F",hl.dsp.window.fullscreen({mode="maximized",action="toggle"}))
hl.bind("SUPER + SHIFT + F",hl.dsp.window.fullscreen_state({internal=0,client=2,action="set"}))
exec("SUPER + T","vanta-bar pane")
exec("SUPER + Space","vanta-bar search")
exec("SUPER + SHIFT + T","vanta-bar merge")
for key,dir in pairs({Left="l",Right="r",Up="u",Down="d"}) do
    hl.bind("SUPER + "..key,hl.dsp.focus({direction=dir}))
    hl.bind("SUPER + SHIFT + "..key,hl.dsp.window.move({direction=dir}))
end
hl.bind("SUPER + Tab",hl.dsp.focus({last=true}))
exec("SUPER + Q","vanta-close")
for key,command in pairs({W="vanta-waydroid",S="vanta-app-steam",L="vanta-app-lutris",G="vanta-app-godot4",B="vanta-app-blender",K="vanta-app-kdenlive"}) do exec("SUPER + SHIFT + "..key,command) end
exec("XF86AudioRaiseVolume","wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+")
exec("XF86AudioLowerVolume","wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-")
exec("XF86AudioMute","wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")
exec("XF86AudioMicMute","wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle")
exec("XF86MonBrightnessUp","brightnessctl set +5%")
exec("XF86MonBrightnessDown","brightnessctl set 5%-")
exec("Print","vanta-shot area")
