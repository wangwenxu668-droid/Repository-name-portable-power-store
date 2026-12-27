# frozen_string_literal: true

module ProductPanelSkeleton
  # 从电商图粗略估计主体外轮廓（假设浅色背景），并加载贴图材质。
  class ImageService
    CATEGORY_DEPTH_RATIO = {
      'generic' => 0.45,
      'cabinet' => 0.42,
      'nightstand' => 0.48,
      'shoe_cabinet' => 0.38,
      'dresser' => 0.40,
      'table' => 0.55
    }.freeze

    CATEGORY_DEFAULT_HEIGHT_MM = {
      'generic' => 800,
      'cabinet' => 720,
      'nightstand' => 550,
      'shoe_cabinet' => 900,
      'dresser' => 750,
      'table' => 750
    }.freeze

    def initialize(model)
      @model = model
    end

    def load_image_rep(path)
      rep = Sketchup::ImageRep.new
      return nil unless rep.load_file(path)

      rep
    end

    def estimate_outline(rep)
      w = rep.width
      h = rep.height
      return fallback_bounds(w, h) if w.zero? || h.zero?

      step = [[w, h].max / 120, 2].max.to_i
      min_x = w
      min_y = h
      max_x = 0
      max_y = 0
      samples = 0
      hits = 0

      y = 0
      while y < h
        x = 0
        while x < w
          samples += 1
          c = safe_color_at(rep, x, y)
          unless background_pixel?(c)
            hits += 1
            min_x = x if x < min_x
            min_y = y if y < min_y
            max_x = x if x > max_x
            max_y = y if y > max_y
          end
          x += step
        end
        y += step
      end

      return fallback_bounds(w, h) if hits < (samples * 0.02)

      bw = [max_x - min_x, 1].max
      bh = [max_y - min_y, 1].max
      aspect = bw.to_f / bh

      {
        aspect_width_over_height: aspect,
        fill_ratio: (bw * bh).to_f / (w * h),
        source_width_px: w,
        source_height_px: h,
        bbox_px: { min_x: min_x, min_y: min_y, max_x: max_x, max_y: max_y }
      }
    end

  # 当未提供尺寸时，用类别默认高度与轮廓宽高比推断外径（毫米）。
    def estimate_dimensions_mm(category, outline, user_mm)
      u = user_mm || {}
      width = positive_num(u[:width])
      depth = positive_num(u[:depth])
      height = positive_num(u[:height])

      cat = CATEGORY_DEPTH_RATIO.key?(category) ? category : 'generic'
      ratio = outline[:aspect_width_over_height] || 1.0

      height ||= CATEGORY_DEFAULT_HEIGHT_MM[cat]
      width ||= (height * ratio).round(1)
      depth ||= (width * CATEGORY_DEPTH_RATIO[cat]).round(1)

      # 若只填了一项，尽量用比例补齐
      if user_mm && positive_num(user_mm[:width]) && !positive_num(user_mm[:height])
        height = (width / ratio).round(1)
      elsif user_mm && positive_num(user_mm[:height]) && !positive_num(user_mm[:width])
        width = (height * ratio).round(1)
      end
      depth = (width * CATEGORY_DEPTH_RATIO[cat]).round(1) unless positive_num(u[:depth])

      { width_mm: width, depth_mm: depth, height_mm: height }
    end

    def create_material_from_image(name, path)
      mats = @model.materials
      safe_name = unique_material_name(mats, name)
      mat = mats.add(safe_name)
      mat.texture = path
      mat
    end

    def safe_color_at_public(rep, x, y)
      safe_color_at(rep, x, y)
    end

    def foreground_pixel_public?(color)
      !background_pixel?(color)
    end

    private

    def safe_color_at(rep, x, y)
      rep.color_at(x, y)
    rescue StandardError
      nil
    end

    def background_pixel?(color)
      return true unless color
      return true if color.alpha && color.alpha < 40

      r = color.red.to_i
      g = color.green.to_i
      b = color.blue.to_i
      brightness = (r + g + b) / 3.0
      brightness > 235 || (brightness > 200 && (r - g).abs < 25 && (g - b).abs < 25)
    end

    def fallback_bounds(w, h)
      {
        aspect_width_over_height: w.to_f / [h, 1].max,
        fill_ratio: 1.0,
        source_width_px: w,
        source_height_px: h,
        bbox_px: { min_x: 0, min_y: 0, max_x: w - 1, max_y: h - 1 }
      }
    end

    def positive_num(v)
      return nil if v.nil? || v.to_s.strip.empty?

      f = v.to_f
      f.positive? ? f : nil
    end

    def unique_material_name(mats, base)
      name = base
      i = 1
      while mats[name]
        name = "#{base}_#{i}"
        i += 1
      end
      name
    end
  end
end