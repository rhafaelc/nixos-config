{ config }:
{
  writablePaths = [
    "${config.home.homeDirectory}/Workspace/Roblox/roblox-obsidian-vault"
    "${config.home.homeDirectory}/Workspace/Roblox/my-roblox-game"
  ];

  mcp.servers.obsidian = {
    type = "remote";
    url = "http://127.0.0.1:27123/mcp/";
    oauth = false;
    headers.Authorization = "Bearer {env:OBSIDIAN_REST_API_KEY}";
  };

  mcp.servers.roblox-studio = {
    type = "local";
    command = [ "cmd.exe" "/c" "%LOCALAPPDATA%\\Roblox\\mcp.bat" ];
    disabled = true;
  };
}
