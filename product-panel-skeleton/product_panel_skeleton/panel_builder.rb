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

    def build_from_specs(specs, options = {})
      t = (options[:thickness_mm] || DEFAULT_THICKNESS_MM).to_f
      materials = options[:materials] || {}
      front_mat = materials[:front]
      back_mat = materials[:back]
      side_mat = materials[:left]
      origin = options[:origin] || Geom::Point3d.new(0, 0, 0)

      specs.map do |spec|
        build_spec_panel(spec, origin, t, front_mat, back_mat, side_mat)
      end
    end

    private

    def build_spec_panel(spec, origin, default_t, front_mat, back_mat, side_mat)
      group = @model.active_entities.add_group
      ents = group.entities
      x = len_mm(spec.x_mm)
      y = len_mm(spec.y_mm)
      z = len_mm(spec.z_mm)
      w = len_mm(spec.w_mm)
      h = len_mm(spec.h_mm)
      d = len_mm(spec.d_mm)
      o = origin + Geom::Vector3d.new(x, y, z)

      case spec.kind
      when :front_face
        face = ents.add_face(o, o + Geom::Vector3d.new(w, 0, 0), o + Geom::Vector3d.new(w, 0, h), o + Geom::Vector3d.new(0, 0, h))
        face.pushpull(-d)
        mat = front_mat
        apply_material_uv(face, mat, spec.uv_rect) if mat && spec.uv_rect
      when :vertical_divider
        face = ents.add_face(o, o + Geom::Vector3d.new(w, 0, 0), o + Geom::Vector3d.new(w, 0, h), o + Geom::Vector3d.new(0, 0, h))
        face.pushpull(d)
        mat = side_mat
      when :horizontal_shelf
        face = ents.add_face(o, o + Geom::Vector3d.new(w, 0, 0), o + Geom::Vector3d.new(w, d, 0), o + Geom::Vector3d.new(0, d, 0))
        face.pushpull(h)
        mat = side_mat
      when :side_left
        face = ents.add_face(o, o + Geom::Vector3d.new(0, d, 0), o + Geom::Vector3d.new(0, d, h), o + Geom::Vector3d.new(0, 0, h))
        face.pushpull(w)
        mat = side_mat
      when :side_right
        face = ents.add_face(o, o + Geom::Vector3d.new(0, 0, h), o + Geom::Vector3d.new(0, d, h), o + Geom::Vector3d.new(0, d, 0))
        face.pushpull(w)
        mat = side_mat
      when :bottom
        face = ents.add_face(o, o + Geom::Vector3d.new(w, 0, 0), o + Geom::Vector3d.new(w, d, 0), o + Geom::Vector3d.new(0, d, 0))
        face.pushpull(h)
        mat = side_mat
      when :top
        face = ents.add_face(o, o + Geom::Vector3d.new(0, d, 0), o + Geom::Vector3d.new(w, d, 0), o + Geom::Vector3d.new(w, 0, 0))
        face.pushpull(h)
        mat = side_mat
      when :back
        oy = o + Geom::Vector3d.new(0, 0, 0)
        face = ents.add_face(oy, oy + Geom::Vector3d.new(w, 0, 0), oy + Geom::Vector3d.new(w, 0, h), oy + Geom::Vector3d.new(0, 0, h))
        face.pushpull(-d)
        mat = back_mat
      end

      apply_material(group, mat, spec.kind) if mat
      component = group.to_component
      component.name = spec.name
      component.definition.name = spec.name
      component
    end

    def apply_material_uv(face, material, uv_rect)
      return unless face && material && uv_rect

      face.material = material
      w = face.bounds.width
      h = face.bounds.height
      u0 = uv_rect[:u0].to_f
      v0 = uv_rect[:v0].to_f
      u1 = uv_rect[:u1].to_f
      v1 = uv_rect[:v1].to_f
      pts = face.outer_loop.vertices.map(&:position)
      face.position_material(material, pts[0], pts[0] + Geom::Vector3d.new(w * (u1 - u0), 0, 0)) if pts.length >= 2
    rescue StandardError
      face.material = material
    end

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
      list = outer.is_a?(Array) ? outer : [outer].compact
      list.each { |f| f.material = material }
    end

    def outer_faces_for_role(group, role)
      faces = group.entities.grep(Sketchup::Face)
      return faces if faces.length <= 1

      faces.max_by { |f| f.area }
    end

    def len_mm(value)
      value.to_f.mm
    end
  end
end