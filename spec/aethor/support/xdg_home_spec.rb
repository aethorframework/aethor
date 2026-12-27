# frozen_string_literal: true

RSpec.describe Aethor::Support::XdgHome do
  def xdg(env = {})
    described_class.new(env:, home: "/home/user")
  end

  it "defaults the state directory under ~/.local/state" do
    expect(xdg.state_dir).to eq("/home/user/.local/state/aethor")
  end

  it "defaults the data directory under ~/.local/share" do
    expect(xdg.data_dir).to eq("/home/user/.local/share/aethor")
  end

  it "defaults the cache directory under ~/.cache" do
    expect(xdg.cache_dir).to eq("/home/user/.cache/aethor")
  end

  it "defaults the configuration directory under ~/.config" do
    expect(xdg.config_dir).to eq("/home/user/.config/aethor")
  end

  it "uses an absolute XDG_CONFIG_HOME" do
    expect(xdg("XDG_CONFIG_HOME" => "/xdg/config").config_dir).to eq("/xdg/config/aethor")
  end

  it "uses an absolute XDG_STATE_HOME" do
    expect(xdg("XDG_STATE_HOME" => "/xdg/state").state_dir).to eq("/xdg/state/aethor")
  end

  it "uses an absolute XDG_DATA_HOME" do
    expect(xdg("XDG_DATA_HOME" => "/xdg/data").data_dir).to eq("/xdg/data/aethor")
  end

  it "uses an absolute XDG_CACHE_HOME" do
    expect(xdg("XDG_CACHE_HOME" => "/xdg/cache").cache_dir).to eq("/xdg/cache/aethor")
  end

  it "ignores a relative XDG variable" do
    expect(xdg("XDG_STATE_HOME" => "relative").state_dir).to eq("/home/user/.local/state/aethor")
  end

  it "ignores a blank XDG variable" do
    expect(xdg("XDG_DATA_HOME" => " ").data_dir).to eq("/home/user/.local/share/aethor")
  end

  it "reads the environment on every call" do
    env = {}
    home = xdg(env)
    env["XDG_STATE_HOME"] = "/later"
    expect(home.state_dir).to eq("/later/aethor")
  end
end
