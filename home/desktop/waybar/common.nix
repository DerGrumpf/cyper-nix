{
  widgets = {
    "group/media" = {
      orientation = "horizontal";

      modules = [
        "mpris"
        "custom/cava"
        "wireplumber"
      ];
    };

    mpris = {
      format = "{player_icon}";
      format-paused = "{status_icon}";
      max-length = 100;
      player-icons = {
        default = "||";
        mpv = "||";
      };
      status-icons = {
        paused = "▶";
      };
    };

    "custom/cava" = {
      exec = "sh ~/.config/waybar/cava.sh";
      format = "{} ♪";
      on-click = "hyprctl dispatch focuswindow class:spotify";
    };

    wireplumber = {
      format = "{volume}%";
      format-muted = "";
      max-volume = 110;
      scroll-step = 0.2;
    };

    "group/hardware" = {
      orientation = "horizontal";
      modules = [
        "cpu"
        "network"
        "memory"
        "disk"
        "temperature"
      ];
    };

    network = {
      # Wifi
      tooltip = true;
      format-wifi = "{icon} ";
      format-icons = [
        "󰤟"
        "󰤢"
        "󰤥"
      ];
      rotate = 0;

      # Ethernet
      format-ethernet = "⇵{bandwidthTotalBits}";
      tooltip-format = "Network: <big><b>{essid}</b></big>\nSignal strength: <b>{signaldBm}dBm ({signalStrength}%)</b>\nFrequency: <b>{frequency}MHz</b>\nInterface: <b>{ifname}</b>\nIP: <b>{ipaddr}/{cidr}</b>\nGateway: <b>{gwaddr}</b>\nNetmask: <b>{netmask}</b>\nCurrent󰈀 : <b>{bandwidthTotalBits}</b>\nUp 󰶣: <b>{bandwidthUpBits}</b>\nDown 󰶡: <b>{bandwidthDownBits}</b>";
      format-linked = "󰈀 {ifname} (No IP)";
      format-disconnected = " ";
      tooltip-format-disconnected = "Disconnected";
      interval = 2;
    };

    memory = {
      interval = 1;
      #rotate = 270;
      format = "{icon} {percentage}%";
      format-icons = [
        "󰝦"
        "󰪞"
        "󰪟"
        "󰪠"
        "󰪡"
        "󰪢"
        "󰪣"
        "󰪤"
        "󰪥"
      ];
      max-length = 10;
    };

    cpu = {
      interval = 1;
      format = "{icon} {usage}%";
      #rotate = 270;
      format-icons = [
        "󰝦"
        "󰪞"
        "󰪟"
        "󰪠"
        "󰪡"
        "󰪢"
        "󰪣"
        "󰪤"
        "󰪥"
      ];
    };

    temperature = {
      format = " {temperatureC}°C";
      thermal-zone = 0;
      hwmon-path = "/sys/class/thermal/thermal_zone1/temp";
      critical-threshold = 80;
    };

    disk = {
      format = " {percentage_free}%";
      tooltip = true;
      tooltip-format = "{free} / {total} ({percentage_free})";
    };

    clock = {
      format = "{:%a %b %d, %I:%M %p}";
      rotate = 0;
      on-click = " ";
      tooltip-format = "<tt>{calendar}</tt>";
      calendar = {
        mode = "month";
        mode-mon-col = 3;
        on-scroll = 1;
        on-click-right = "mode";
        format = {
          months = "<span color='#cba6f7'><b>{}</b></span>";
          weekdays = "<span color='#74c7ec'><b>{}</b></span>";
          today = "<span color='#f38ba8'><b>{}</b></span>";
        };
      };
      actions = {
        on-click-right = "mode";
        on-click-forward = "tz_up";
        on-click-backward = "tz_down";
        on-scroll-up = "shift_up";
        on-scroll-down = "shift_down";
      };
    };

    "custom/nixicon" = {
      format = " ";
      on-click = "rofi -show drun -theme $HOME/.config/rofi/custom.rasi";
      tooltip = false;
    };

    "custom/weather" = {
      format = "{}";
      return-type = "json";
      exec = ''
        curl -sf --max-time 10 "https://api.openweathermap.org/data/2.5/weather?lat=52.281311&lon=10.527029&appid=$(cat ~/.config/sops-nix/secrets/system/openweather)&units=metric&lang=en" | jq -c '{text: "\(.name) \(.main.temp)C°"}'
      '';
      interval = 120;
      on-click = ''
        data=$(curl -sf --max-time 10 "https://api.openweathermap.org/data/2.5/weather?lat=52.281311&lon=10.527029&appid=$(cat ~/.config/sops-nix/secrets/system/openweather)&units=metric&lang=en") || { notify-send "Weather" "Request failed"; exit 1; }

        text=$(echo "$data" | jq -r '
          def c($col; $v): "<span foreground=\"\($col)\">\($v)</span>";
          def temp: if . < 0 then "#89b4fa" elif . < 10 then "#89dceb" elif . < 20 then "#a6e3a1" elif . < 28 then "#fab387" else "#f38ba8" end;
          def hum: if . < 30 then "#fab387" elif . <= 60 then "#a6e3a1" else "#89b4fa" end;
          def wind: if . < 5 then "#a6e3a1" elif . < 11 then "#f9e2af" else "#f38ba8" end;
          def cloud: if . < 25 then "#f9e2af" elif . < 70 then "#94e2d5" else "#9399b2" end;

          "\uf041  \(.name | @html)",
          "",
          "\uf2c9  Temperature  \(c(.main.temp | temp; "\(.main.temp) °C"))",
          "\uf007  Feels like   \(c(.main.feels_like | temp; "\(.main.feels_like) °C"))",
          "\ue373  Humidity     \(c(.main.humidity | hum; "\(.main.humidity) %"))",
          "\ue34b  Wind         \(c(.wind.speed | wind; "\(.wind.speed) m/s"))",
          "\uf0c2  Clouds       \(c(.clouds.all | cloud; "\(.clouds.all) %"))",
          "\ue34c  Sunrise      \(c("#f9e2af"; .sys.sunrise | strflocaltime("%H:%M")))",
          "\ue34d  Sunset       \(c("#fab387"; .sys.sunset | strflocaltime("%H:%M")))"
        ')

        rofi -dmenu -theme ~/.config/rofi/weather.rasi -mesg "$text" < /dev/null
      '';
    };

    "custom/wallpaper" = {
      format = "【{} 】";
      exec = "basename $(awww query | grep -oP 'image: \\K.*')";
      interval = 5;
      on-click = "waypaper";
      tooltip = true;
      tooltip-format = "{}";
      max-length = 30;
    };
  };

}
