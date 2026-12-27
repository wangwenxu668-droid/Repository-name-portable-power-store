# frozen_string_literal: true

module ProductPanelSkeleton
  # 生成六面分离板件，每块为独立组件；默认板厚 15mm。
  class PanelBuilder
    DEFAULT_THICKNESS_MM = 15.0

    def initialize(model)
      @model = model
    end

    def build_carcass(dims_mm, options = {})
      t = len_mm(options[:thickness_mm] || DEFAULT_THICKNESS_MM)
      w = len_mm(dims_mm[:width_mm])
      d = len_mm(dims_mm[:depth_mm])
      h = len_mm(dims_mm[:height_mm])
      materials = options[:materials] || {}
      include_front = options.fetch(:include_front, true)
      origin = options[:origin] || Geom::Point3d.new(0, 0, 0)

      panels = []
      panels << build_panel(:left, origin, t, w, d, h, materials[:left])
      panels << build_panel(:right, origin, t, w, d, h, materials[:right])
      panels << build_panel(:bottom, origin, t, w, d, h, materials[:bottom])
      panels << build_panel(:top, origin, t, w, d, h, materials[:top])
      panels << build_panel(:back, origin, t, w, d, h, materials[:back])
      panels << build_panel(:front, origin, t, w, d, h, materials[:front]) if include_front

      panels
    end

    private

    def build_panel(role, origin, t, w, d, h, material)
      name = Strings::PANEL_NAMES[role]
      group = @model.active_entities.add_group
      ents = group.entities

      case role
      when :left
        face = ents.add_face(
          origin,
          origin + Geom::Vector3d.new(0, d, 0),
          origin + Geom::Vector3d.new(0, d, h),
          origin + Geom::Vector3d.new(0, 0, h)
        )
        face.pushpull(t)
      when :right
        ox = origin + Geom::Vector3d.new(w - t, 0, 0)
        face = ents.add_face(
          ox,
          ox + Geom::Vector3d.new(0, 0, h),
          ox + Geom::Vector3d.new(0, d, h),
          ox + Geom::Vector3d.new(0, d, 0)
        )
        face.pushpull(t)
      when :bottom
        face = ents.add_face(
          origin,
          origin + Geom::Vector3d.new(w, 0, 0),
          origin + Geom::Vector3d.new(w, d, 0),
          origin + Geom::Vector3d.new(0, d, 0)
        )
        face.pushpull(t)
      when :top
        oz = origin + Geom::Vector3d.new(0, 0, h - t)
        face = ents.add_face(
          oz,
          oz + Geom::Vector3d.new(0, d, 0),
          oz + Geom::Vector3d.new(w, d, 0),
          oz + Geom::Vector3d.new(w, 0, 0)
        )
        face.pushpull(t)
      when :back
        oy = origin + Geom::Vector3d.new(0, d - t, 0)
        face = ents.add_face(
          oy,
          oy + Geom::Vector3d.new(w, 0, 0),
          oy + Geom::Vector3d.new(w, 0, h),
          oy + Geom::Vector3d.new(0, 0, h)
        )
        face.pushpull(t)
      when :front
        face = ents.add_face(
          origin,
          origin + Geom::Vector3d.new(0, 0, h),
          origin + Geom::Vector3d.new(w, 0, h),
          origin + Geom::Vector3d.new(w, 0, 0)
        )
        face.pushpull(-t)
      end

      apply_material(group, material, role)
      component = group.to_component
      component.name = name
      component.definition.name = name
      component
    end

    def apply_material(group, material, role)
      return unless material

      group.material = material
      outer = outer_faces_for_role(group, role)
      outer.each { |f| f.material = material }
    end

    def outer_faces_for_role(group, role)
      faces = group.entities.grep(Sketchup::Face)
      return faces if faces.length <= 1

      # 取面积最大的一面作为贴图外露面（骨架编辑时通常只看主平面）
      faces.max_by { |f| f.area }
    end

    def len_mm(value)
      value.to_f.mm
    end
  end
end