# frozen_string_literal: true

require 'sketchup.rb'

plugin_root = File.join(ProductPanelSkeleton::PLUGIN_DIR, 'product_panel_skeleton')
%w[strings.rb image_service.rb panel_builder.rb silhouette_analyzer.rb dialog.rb].each do |file|
  load File.join(plugin_root, file)
end

module ProductPanelSkeleton
  @dialog = nil

  def self.show_dialog
    @dialog ||= Dialog.new
    @dialog.show
  end

  unless file_loaded?(__FILE__)
    menu = UI.menu('Plugins')
    menu.add_item(Strings::CMD_OPEN) { ProductPanelSkeleton.show_dialog }

    toolbar = UI::Toolbar.new(Strings::TOOLBAR)
    cmd = UI::Command.new(Strings::CMD_OPEN) { ProductPanelSkeleton.show_dialog }
    cmd.tooltip = Strings::CMD_OPEN
    cmd.status_bar_text = '从电商产品图生成可编辑的分离式板件骨架'
    toolbar.add_item(cmd)
    toolbar.restore

    file_loaded(__FILE__)
  end
end