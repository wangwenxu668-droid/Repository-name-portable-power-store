# frozen_string_literal: true

module ProductPanelSkeleton
  # 从正视轮廓识别拐角与主次断线，拆分为多块分离板件描述（正视/侧视/层板等）。
  class SilhouetteAnalyzer
    MIN_CELL_FILL = 0.52
    BOX_LIKE_FILL = 0.82
    EDGE_CLUSTER_RATIO = 0.28

    PanelSpec = Struct.new(
      :kind, :name, :x_mm, :y_mm, :z_mm,
      :w_mm, :h_mm, :d_mm, :uv_rect,
      keyword_init: true
    )

    def initialize(image_service)
      @image_service = image_service
    end

    def analyze(rep, outline, dims_mm)
      bbox = outline[:bbox_px]
      mask = build_mask(rep, bbox)
      return { mode: :box, specs: [], mask_stats: { fill: 1.0 } } if mask.empty?

      fill = mask_foreground_ratio(mask)
      v_lines = cluster_lines(collect_vertical_edges(mask), mask[0].length)
      h_lines = cluster_lines(collect_horizontal_edges(mask), mask.length)

      regions = partition_rects(mask, v_lines, h_lines)
      box_like = fill >= BOX_LIKE_FILL && regions.length <= 1 && v_lines.length <= 1 && h_lines.length <= 1

      return { mode: :box, specs: [], mask_stats: { fill: fill }, regions: regions } if box_like

      specs = build_specs_from_mask(mask, bbox, dims_mm, v_lines, h_lines, regions)
      { mode: :decomposed, specs: specs, mask_stats: { fill: fill, regions: regions.length } }
    end

    private

    def build_mask(rep, bbox)
      w = rep.width
      h = rep.height
      x0 = bbox[:min_x].to_i
      y0 = bbox[:min_y].to_i
      x1 = bbox[:max_x].to_i
      y1 = bbox[:max_y].to_i
      bw = [x1 - x0, 1].max
      bh = [y1 - y0, 1].max
      target_w = [[bw, 160].min, 24].max
      scale = target_w.to_f / bw
      target_h = [[(bh * scale).round, 24].max, 320].min

      grid = Array.new(target_h) { Array.new(target_w, 0) }
      step_x = bw / target_w.to_f
      step_y = bh / target_h.to_f

      target_h.times do |gy|
        target_w.times do |gx|
          sx = x0 + (gx * step_x).floor
          sy = y0 + (gy * step_y).floor
          c = @image_service.safe_color_at_public(rep, sx, sy)
          grid[gy][gx] = @image_service.foreground_pixel_public?(c) ? 1 : 0
        end
      end
      grid
    end

    def mask_foreground_ratio(mask)
      total = 0
      hits = 0
      mask.each do |row|
        row.each do |v|
          total += 1
          hits += 1 if v == 1
        end
      end
      return 0.0 if total.zero?

      hits.to_f / total
    end

    def collect_vertical_edges(mask)
      votes = Hash.new(0)
      mask.each do |row|
        row.each_with_index do |v, x|
          next if x.zero?

          votes[x] += 1 if row[x - 1] != v
        end
      end
      votes
    end

    def collect_horizontal_edges(mask)
      votes = Hash.new(0)
      mask.each_with_index do |row, y|
        next if y.zero?

        prev = mask[y - 1]
        row.each_with_index do |v, x|
          votes[y] += 1 if prev[x] != v
        end
      end
      votes
    end

    def cluster_lines(votes, span)
      return [] if votes.empty?

      threshold = [span * EDGE_CLUSTER_RATIO, 4].max
      sorted = votes.select { |_, c| c >= threshold }.keys.sort
      merge_close_lines(sorted, [span * 0.06, 3].max)
    end

    def merge_close_lines(lines, gap)
      return [] if lines.empty?

      merged = [lines.first]
      lines.drop(1).each do |x|
        merged << x if (x - merged.last) > gap
      end
      merged
    end

    def partition_rects(mask, v_lines, h_lines)
      xs = [0] + v_lines + [mask[0].length]
      ys = [0] + h_lines + [mask.length]
      rects = []
      (0...(ys.length - 1)).each do |yi|
        (0...(xs.length - 1)).each do |xi|
          x0 = xs[xi]
          x1 = xs[xi + 1]
          y0 = ys[yi]
          y1 = ys[yi + 1]
          fill = cell_fill(mask, x0, y0, x1, y1)
          next if fill < MIN_CELL_FILL

          rects << { x0: x0, x1: x1, y0: y0, y1: y1, fill: fill }
        end
      end

      return rects if rects.length > 1

      recursive = partition_recursive(mask, 0, 0, mask[0].length, mask.length)
      recursive.empty? ? rects : recursive
    end

    def partition_recursive(mask, x0, y0, x1, y1)
      w = x1 - x0
      h = y1 - y0
      return [] if w < 3 || h < 3
      return [{ x0: x0, x1: x1, y0: y0, y1: y1, fill: cell_fill(mask, x0, y0, x1, y1) }] if cell_fill(mask, x0, y0, x1, y1) >= 0.92

      v_cut = find_empty_vertical_line(mask, x0, y0, x1, y1)
      if v_cut
        left = partition_recursive(mask, x0, y0, v_cut, y1)
        right = partition_recursive(mask, v_cut, y0, x1, y1)
        return left + right
      end

      h_cut = find_empty_horizontal_line(mask, x0, y0, x1, y1)
      if h_cut
        top = partition_recursive(mask, x0, y0, x1, h_cut)
        bottom = partition_recursive(mask, x0, h_cut, x1, y1)
        return top + bottom
      end

      fill = cell_fill(mask, x0, y0, x1, y1)
      fill >= MIN_CELL_FILL ? [{ x0: x0, x1: x1, y0: y0, y1: y1, fill: fill }] : []
    end

    def find_empty_vertical_line(mask, x0, y0, x1, y1)
      ((x0 + 1)...(x1 - 1)).each do |x|
        next unless (y0...y1).all? { |y| mask[y][x].zero? }
        next unless (y0...y1).any? { |y| mask[y][x - 1] == 1 }
        next unless (y0...y1).any? { |y| mask[y][x] == 0 && x + 1 < x1 && mask[y][x + 1] == 1 }

        return x
      end
      nil
    end

    def find_empty_horizontal_line(mask, x0, y0, x1, y1)
      ((y0 + 1)...(y1 - 1)).each do |y|
        next unless (x0...x1).all? { |x| mask[y][x].zero? }
        next unless (x0...x1).any? { |x| mask[y - 1][x] == 1 }
        next unless (x0...x1).any? { |x| mask[y][x].zero? && y + 1 < y1 && mask[y + 1][x] == 1 }

        return y
      end
      nil
    end

    def cell_fill(mask, x0, y0, x1, y1)
      total = 0
      hits = 0
      (y0...y1).each do |y|
        (x0...x1).each do |x|
          total += 1
          hits += 1 if mask[y][x] == 1
        end
      end
      return 0.0 if total.zero?

      hits.to_f / total
    end

    def build_specs_from_mask(mask, bbox_px, dims_mm, v_lines, h_lines, regions)
      mw = mask[0].length.to_f
      mh = mask.length.to_f
      total_w = dims_mm[:width_mm].to_f
      total_h = dims_mm[:height_mm].to_f
      depth = dims_mm[:depth_mm].to_f
      thickness = PanelBuilder::DEFAULT_THICKNESS_MM

      specs = []
      idx = 1
      regions.each do |r|
        x_mm = (r[:x0] / mw) * total_w
        z_mm = ((mh - r[:y1]) / mh) * total_h
        w_mm = ((r[:x1] - r[:x0]) / mw) * total_w
        h_mm = ((r[:y1] - r[:y0]) / mh) * total_h
        uv = {
          u0: r[:x0] / mw, v0: r[:y0] / mh,
          u1: r[:x1] / mw, v1: r[:y1] / mh
        }
        specs << PanelSpec.new(
          kind: :front_face,
          name: "正视板件#{idx}",
          x_mm: x_mm, y_mm: 0, z_mm: z_mm,
          w_mm: w_mm, h_mm: h_mm, d_mm: thickness,
          uv_rect: uv
        )
        idx += 1
      end

      xs = ([0] + v_lines + [mask[0].length]).uniq.sort
      ys = ([0] + h_lines + [mask.length]).uniq.sort
      div_idx = 1
      (0...(xs.length - 1)).each do |xi|
        x_line = xs[xi + 1]
        next if xi.zero?

        left_cell = regions_any_at_column?(regions, xs[xi - 1], xs[xi])
        right_cell = regions_any_at_column?(regions, xs[xi], xs[xi + 1])
        next unless left_cell && right_cell

        z0, z1, h_span = vertical_span_for_column(mask, x_line)
        next unless h_span.positive?

        x_mm = (x_line / mw) * total_w
        z_mm = ((mh - z1) / mh) * total_h
        h_mm = (h_span / mh) * total_h
        specs << PanelSpec.new(
          kind: :vertical_divider,
          name: "竖隔板#{div_idx}",
          x_mm: x_mm - thickness / 2.0, y_mm: 0, z_mm: z_mm,
          w_mm: thickness, h_mm: h_mm, d_mm: depth,
          uv_rect: nil
        )
        div_idx += 1
      end

      shelf_idx = 1
      (0...(ys.length - 1)).each do |yi|
        y_line = ys[yi + 1]
        next if yi.zero?

        lower = regions_any_at_row?(regions, ys[yi - 1], ys[yi])
        upper = regions_any_at_row?(regions, ys[yi], ys[yi + 1])
        next unless lower && upper

        x0, x1, w_span = horizontal_span_for_row(mask, y_line)
        next unless w_span.positive?

        x_mm = (x0 / mw) * total_w
        z_mm = ((mh - y_line) / mh) * total_h
        w_mm = (w_span / mw) * total_w
        specs << PanelSpec.new(
          kind: :horizontal_shelf,
          name: "横隔板#{shelf_idx}",
          x_mm: x_mm, y_mm: 0, z_mm: z_mm,
          w_mm: w_mm, h_mm: thickness, d_mm: depth,
          uv_rect: nil
        )
        shelf_idx += 1
      end

      specs.concat(envelope_specs(mask, total_w, total_h, depth, thickness))
      specs
    end

    def regions_any_at_column?(regions, x0, x1)
      regions.any? { |r| r[:x0] < x1 && r[:x1] > x0 }
    end

    def regions_any_at_row?(regions, y0, y1)
      regions.any? { |r| r[:y0] < y1 && r[:y1] > y0 }
    end

    def vertical_span_for_column(mask, x)
      y0 = nil
      y1 = nil
      mask.each_with_index do |row, y|
        next unless x < row.length && row[x] == 1

        y0 = y if y0.nil?
        y1 = y
      end
      return [0, 0, 0] unless y0

      [y0, y1 + 1, y1 + 1 - y0]
    end

    def horizontal_span_for_row(mask, y)
      return [0, 0, 0] if y >= mask.length

      row = mask[y]
      x0 = nil
      x1 = nil
      row.each_with_index do |v, x|
        next unless v == 1

        x0 = x if x0.nil?
        x1 = x
      end
      return [0, 0, 0] unless x0

      [x0, x1 + 1, x1 + 1 - x0]
    end

    def envelope_specs(mask, total_w, total_h, depth, thickness)
      specs = []
      left_touch = edge_touch?(mask, :left)
      right_touch = edge_touch?(mask, :right)
      top_touch = edge_touch?(mask, :top)
      bottom_touch = edge_touch?(mask, :bottom)

      if left_touch
        specs << PanelSpec.new(kind: :side_left, name: '左侧板', x_mm: 0, y_mm: 0, z_mm: 0,
                               w_mm: thickness, h_mm: total_h, d_mm: depth, uv_rect: nil)
      end
      if right_touch
        specs << PanelSpec.new(kind: :side_right, name: '右侧板', x_mm: total_w - thickness, y_mm: 0, z_mm: 0,
                               w_mm: thickness, h_mm: total_h, d_mm: depth, uv_rect: nil)
      end
      if bottom_touch
        specs << PanelSpec.new(kind: :bottom, name: '底板', x_mm: 0, y_mm: 0, z_mm: 0,
                               w_mm: total_w, h_mm: thickness, d_mm: depth, uv_rect: nil)
      end
      if top_touch
        specs << PanelSpec.new(kind: :top, name: '顶板', x_mm: 0, y_mm: 0, z_mm: total_h - thickness,
                               w_mm: total_w, h_mm: thickness, d_mm: depth, uv_rect: nil)
      end

      specs << PanelSpec.new(kind: :back, name: '背板', x_mm: 0, y_mm: depth - thickness, z_mm: 0,
                             w_mm: total_w, h_mm: total_h, d_mm: thickness, uv_rect: nil)
      specs
    end

    def edge_touch?(mask, edge)
      case edge
      when :left
        mask.sum { |row| row.first } > mask.length * 0.35
      when :right
        mask.sum { |row| row.last } > mask.length * 0.35
      when :top
        mask.first.sum > mask[0].length * 0.35
      when :bottom
        mask.last.sum > mask[0].length * 0.35
      else
        false
      end
    end
  end
end