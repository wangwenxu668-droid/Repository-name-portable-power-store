# frozen_string_literal: true

module ProductPanelSkeleton
  module Strings
    MENU = '产品图转板件骨架'.freeze
    TOOLBAR = '产品图转板件骨架'.freeze
    CMD_OPEN = '导入图片生成板件'.freeze

    PANEL_NAMES = {
      left: '左侧板',
      right: '右侧板',
      top: '顶板',
      bottom: '底板',
      back: '背板',
      front: '前板'
    }.freeze

    VIEW_KEYS = %i[front side top back].freeze
  end
end