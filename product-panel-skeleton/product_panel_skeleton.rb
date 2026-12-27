# frozen_string_literal: true

require 'sketchup.rb'
require 'extensions.rb'

module ProductPanelSkeleton
  PLUGIN_ID = 'product_panel_skeleton'.freeze
  PLUGIN_NAME = '产品图转板件骨架'.freeze
  PLUGIN_VERSION = '1.0.0'.freeze
  PLUGIN_DIR = File.dirname(__FILE__).freeze
end

unless file_loaded?(__FILE__)
  loader = File.join(ProductPanelSkeleton::PLUGIN_DIR, 'product_panel_skeleton', 'main.rb')
  extension = SketchupExtension.new(ProductPanelSkeleton::PLUGIN_NAME, loader)
  extension.creator = 'Portable Power Store'
  extension.version = ProductPanelSkeleton::PLUGIN_VERSION
  extension.description = '从电商产品图生成可编辑的分离式板件骨架（SketchUp 2020+）'
  Sketchup.register_extension(extension, true)
  file_loaded(__FILE__)
end