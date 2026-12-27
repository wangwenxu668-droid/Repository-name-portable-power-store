# frozen_string_literal: true

require 'json'

module ProductPanelSkeleton
  class Dialog
    def initialize
      @dialog = nil
    end

    def show
      @dialog ||= build_dialog
      @dialog.show
    end

    def build_dialog
      html_path = File.join(ProductPanelSkeleton::PLUGIN_DIR, 'product_panel_skeleton', 'assets', 'ui.html')
      dlg = UI::HtmlDialog.new(
        dialog_title: Strings::MENU,
        preferences_key: ProductPanelSkeleton::PLUGIN_ID,
        scrollable: true,
        resizable: true,
        width: 520,
        height: 640,
        style: UI::HtmlDialog::STYLE_DIALOG
      )
      dlg.set_file(html_path)
      dlg.add_action_callback('pick_images') { |_d, _p| pick_images(dlg) }
      dlg.add_action_callback('generate') { |_d, payload| generate_from_payload(dlg, payload) }
      dlg.add_action_callback('ready') { |_d, _p| dlg.execute_script('window.pluginReady && window.pluginReady()') }
      dlg
    end

    private

    def pick_images(dlg)
      paths = UI.openpanel(
        '选择产品图片（可多选）',
        nil,
        '图片文件|*.jpg;*.jpeg;*.png;*.bmp;*.tif;*.tiff;||',
        true
      )
      return unless paths

      list = paths.is_a?(Array) ? paths : [paths]
      dlg.execute_script("window.onImagesPicked(#{list.to_json})")
    end

    def generate_from_payload(dlg, payload_json)
      data = JSON.parse(payload_json)
      model = Sketchup.active_model
      model.start_operation(Strings::MENU, true)
      begin
        result = Generator.new(model).run(data)
        model.commit_operation
        dlg.execute_script("window.onGenerateDone(#{result.to_json})")
      rescue StandardError => e
        model.abort_operation
        err = { ok: false, message: e.message }
        dlg.execute_script("window.onGenerateDone(#{err.to_json})")
      end
    end
  end

  # 协调图片、尺寸估计与几何生成
  class Generator
    def initialize(model)
      @model = model
      @image_service = ImageService.new(model)
      @builder = PanelBuilder.new(model)
    end

    def run(data)
      images = data['images'] || []
      raise '请至少导入一张产品图片。' if images.empty?

      category = data['category'] || 'generic'
      thickness = (data['thickness_mm'] || PanelBuilder::DEFAULT_THICKNESS_MM).to_f
      include_front = data.fetch('include_front', true)

      user_mm = {
        width: data['width_mm'],
        depth: data['depth_mm'],
        height: data['height_mm']
      }

      view_map = data['view_map'] || {}
      primary_path = images.first
      primary_rep = @image_service.load_image_rep(primary_path)
      raise "无法读取图片：#{primary_path}" unless primary_rep

      outline = @image_service.estimate_outline(primary_rep)
      dims = @image_service.estimate_dimensions_mm(category, outline, user_mm)

      materials = build_materials(images, view_map)

      analyzer = SilhouetteAnalyzer.new(@image_service)
      analysis = analyzer.analyze(primary_rep, outline, dims)

      panels = if analysis[:mode] == :box
                 @builder.build_carcass(
                   dims,
                   thickness_mm: thickness,
                   include_front: include_front,
                   materials: materials,
                   origin: Geom::Point3d.new(0, 0, 0)
                 )
               else
                 specs = analysis[:specs]
                 specs = specs.reject { |s| s.kind == :front_face } unless include_front
                 @builder.build_from_specs(
                   specs,
                   thickness_mm: thickness,
                   materials: materials,
                   origin: Geom::Point3d.new(0, 0, 0)
                 )
               end

      model_name = data['model_name'].to_s.strip
      model_name = '产品板件骨架' if model_name.empty?
      mode_label = analysis[:mode] == :box ? '标准柜体六面' : '轮廓拆板'
      panels.each do |inst|
        inst.definition.name = "#{model_name}_#{inst.definition.name}"
      end

      @model.selection.clear
      panels.each { |p| @model.selection.add(p) }

      {
        ok: true,
        message: "已生成 #{panels.length} 块分离板件（#{mode_label}）。",
        dimensions_mm: dims,
        outline: outline,
        build_mode: analysis[:mode].to_s,
        panel_count: panels.length
      }
    end

    def build_materials(image_paths, view_map)
      mats = {}
      path_by_view = {}
      image_paths.each_with_index do |path, idx|
        key = view_map[path] || view_map[idx.to_s] || default_view_for_index(idx)
        path_by_view[key] ||= path
      end

      path_by_view.each do |view, path|
        mat = @image_service.create_material_from_image("贴图_#{view}", path)
        case view.to_s
        when 'front' then mats[:front] = mat
        when 'side' then mats[:left] = mat
        when 'back' then mats[:back] = mat
        when 'top' then mats[:top] = mat
        end
      end

      # 仅一张图时默认贴在前板，并复制到侧板便于预览（用户可替换）
      if image_paths.length == 1 && mats[:front].nil?
        m = @image_service.create_material_from_image('贴图_正视', image_paths.first)
        mats[:front] = m
      end

      mats
    end

    def default_view_for_index(idx)
      %w[front side top back][idx] || 'front'
    end
  end
end