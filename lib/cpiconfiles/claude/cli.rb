# frozen_string_literal: true

require "optparse"
require "fileutils"
require "digest"
require "json"

module Cpiconfiles
  module Claude
    class Cli
      def initialize(argv:)
        @argv = argv.dup
      end

      def run
        global_opts = {}
        parser = OptionParser.new do |o|
          o.on("--data FILE", "Management data file (required)") { |v| global_opts[:data] = v }
          o.on("--format FORMAT", "Output format: text|json (default: text)") { |v| global_opts[:format] = v }
        end

        remaining = parser.order!(@argv.dup)
        subcommand = remaining.shift
        sub_args = remaining

        unless global_opts[:data]
          $stderr.puts "ERROR: --data FILE is required"
          return 2
        end

        @data_path = global_opts[:data]
        @format = global_opts[:format] || "text"
        load_state

        case subcommand
        when "scan"           then cmd_scan(sub_args)
        when "snapshot"       then cmd_snapshot(sub_args)
        when "group"          then cmd_group(sub_args)
        when "copy"           then cmd_copy(sub_args)
        when "storage"        then cmd_storage(sub_args)
        when "history"        then cmd_history(sub_args)
        else
          $stderr.puts "ERROR: unknown subcommand: #{subcommand}"
          2
        end
      rescue OptionParser::InvalidOption => e
        $stderr.puts "ERROR: #{e.message}"
        2
      rescue Cpiconfiles::Claude::Error => e
        $stderr.puts "ERROR: #{e.message}"
        1
      end

      private

      # ── State management ──────────────────────────────────────────

      def load_state
        storage = Storage.new(path: @data_path)
        if storage.exist?
          raw = storage.load
          deserialize_state(raw)
        else
          init_empty_state
        end
      end

      def save_state
        storage = Storage.new(path: @data_path)
        storage.save(serialize_state)
      end

      def init_empty_state
        @stdt = ScanTargetDirectoryTable.new
        @snapshot_dirs = {}
        @global_table = GlobalIconFileGroupTable.new
        @copy_table = CopyMappingTable.new
        @current_selection = nil
      end

      def serialize_state
        {
          "scan_target_directory_table" => @stdt.to_h,
          "snapshot_directories" => @snapshot_dirs.transform_values(&:to_h),
          "global_icon_file_group_table" => @global_table.to_h,
          "copy_mapping_table" => @copy_table.to_h,
          "current_selection" => @current_selection
        }
      end

      def deserialize_state(raw)
        @stdt = ScanTargetDirectoryTable.from_h(raw["scan_target_directory_table"] || {})
        @snapshot_dirs = {}
        (raw["snapshot_directories"] || {}).each do |k, v|
          sd = SnapshotDirectory.from_h(v)
          @snapshot_dirs[k.to_i] = sd
        end
        @global_table = GlobalIconFileGroupTable.from_h(raw["global_icon_file_group_table"] || {})
        @copy_table = CopyMappingTable.from_h(raw["copy_mapping_table"] || {})
        @current_selection = raw["current_selection"]
      end

      # ── Subcommands ───────────────────────────────────────────────

      def cmd_scan(args)
        opts = {}
        OptionParser.new { |o| o.on("--source DIR") { |v| opts[:source] = v } }.parse!(args)
        raise ArgumentError, "--source DIR is required" unless opts[:source]

        scanner = Scanner.new(image_meta: ImageMeta.new)
        results = scanner.scan(opts[:source])
        output_scan_results(results)
        0
      end

      def cmd_snapshot(args)
        sub = args.shift
        if sub == "show"
          cmd_snapshot_show(args)
        else
          args.unshift(sub) if sub
          cmd_snapshot_create(args)
        end
      end

      def cmd_snapshot_create(args)
        opts = {}
        OptionParser.new { |o| o.on("--source DIR") { |v| opts[:source] = v } }.parse!(args)
        raise ArgumentError, "--source DIR is required" unless opts[:source]

        source_dir = File.expand_path(opts[:source])
        scanner = Scanner.new(image_meta: ImageMeta.new)
        scan_results = scanner.scan(source_dir)

        std = @stdt.find_or_add(directory_path: source_dir)
        sd = find_or_create_snapshot_dir(std.scan_target_directory_id)

        snapshot_id = sd.next_snapshot_id
        isd_path = "#{std.scan_target_directory_id}/#{snapshot_id}"

        ift = IconFileTable.new
        ifgt = IconFileGroupTable.new
        ifgit = IconFileGroupItemTable.new

        groups = group_scan_results(scan_results)
        groups.each do |group_key, files|
          dir_path, prefix = group_key
          group = ifgt.add(directory_path: dir_path, prefix: prefix)
          files.each do |fr|
            icon_file = ift.add(file_path: fr[:file_path], sha256: fr[:sha256], width: fr[:width], height: fr[:height])
            ifgit.add(icon_file_group_id: group.icon_file_group_id, icon_file_id: icon_file.icon_file_id)
            group.add_icon_file(icon_file)
          end
        end

        isd = IndividualSnapshotDirectory.new(
          directory_path: isd_path,
          individual_snapshot_id: snapshot_id,
          icon_file_group_table: ifgt,
          icon_file_table: ift,
          icon_file_group_item_table: ifgit
        )

        snapshot = IndividualSnapshot.new(
          individual_snapshot_id: snapshot_id,
          scan_target_directory_id: std.scan_target_directory_id,
          created_at: Time.now,
          individual_snapshot_directory_path: isd_path
        )

        sd.snapshot_table.add(snapshot)
        sd.add_individual_snapshot_directory(isd)
        @global_table.update(
          scan_target_directory_id: std.scan_target_directory_id,
          individual_snapshot_directory_path: isd_path
        )
        save_state

        output_snapshot_created(snapshot, ifgt)
        0
      end

      def cmd_snapshot_show(args)
        opts = {}
        OptionParser.new do |o|
          o.on("--source DIR") { |v| opts[:source] = v }
          o.on("--seq N", Integer) { |v| opts[:seq] = v }
        end.parse!(args)
        raise ArgumentError, "--source DIR and --seq N are required" unless opts[:source] && opts[:seq]

        source_dir = File.expand_path(opts[:source])
        std = @stdt.find_by_path(source_dir)
        raise SnapshotError, "no snapshot for: #{source_dir}" unless std

        sd = @snapshot_dirs[std.scan_target_directory_id]
        raise SnapshotError, "no snapshot directory for: #{source_dir}" unless sd

        snapshot = sd.snapshot_table.find_by_id(opts[:seq])
        raise SnapshotError, "snapshot ##{opts[:seq]} not found" unless snapshot

        isd = sd.find_individual_snapshot_directory(snapshot.individual_snapshot_id)
        output_snapshot_show(snapshot, isd)
        0
      end

      def cmd_group(args)
        sub = args.shift
        case sub
        when "list"   then cmd_group_list(args)
        when "select" then cmd_group_select(args)
        when "sample" then cmd_group_sample(args)
        else
          $stderr.puts "ERROR: unknown group subcommand: #{sub}"
          2
        end
      end

      def cmd_group_list(args)
        opts = {}
        OptionParser.new { |o| o.on("--sizes SIZES") { |v| opts[:sizes] = v.split(",") } }.parse!(args)

        groups = all_groups_from_global
        groups = groups.select { |g| g.include_sizes?(opts[:sizes]) } if opts[:sizes]
        output_group_list(groups)
        0
      end

      def cmd_group_select(args)
        opts = { id: nil }
        OptionParser.new { |o| o.on("--id N", Integer) { |v| opts[:id] = v } }.parse!(args)

        if opts[:id]
          group = find_group_by_id(opts[:id])
          raise UnknownGroupError, "group ##{opts[:id]} not found" unless group

          @current_selection = opts[:id]
          puts @format == "json" ? JSON.generate({ selected_id: opts[:id] }) : "Selected group ##{opts[:id]}"
        else
          @current_selection = nil
          puts @format == "json" ? JSON.generate({ selected_id: nil }) : "Cleared selection"
        end
        save_state
        0
      end

      def cmd_group_sample(args)
        opts = {}
        OptionParser.new { |o| o.on("--sizes SIZES") { |v| opts[:sizes] = v.split(",") } }.parse!(args)
        raise ArgumentError, "--sizes is required" unless opts[:sizes]

        candidates = all_groups_from_global.select do |g|
          g.include_sizes?(opts[:sizes]) && !@copy_table.copied?(g.icon_file_group_id)
        end
        raise NoCandidateError, "no uncopied groups matching sizes #{opts[:sizes].join(",")}" if candidates.empty?

        group = candidates.sample
        @current_selection = group.icon_file_group_id
        save_state

        output_group_list([group])
        0
      end

      def cmd_copy(args)
        opts = {}
        OptionParser.new { |o| o.on("--dest DIR") { |v| opts[:dest] = v } }.parse!(args)
        raise ArgumentError, "--dest DIR is required" unless opts[:dest]
        raise Error, "no group selected; use 'group select --id N' first" unless @current_selection

        source_group = find_group_by_id(@current_selection)
        raise UnknownGroupError, "selected group ##{@current_selection} not found" unless source_group
        raise EmptyGroupError, "selected group has no files" if source_group.size.zero?
        raise CopyError, "group ##{@current_selection} has already been copied" if @copy_table.copied?(source_group.icon_file_group_id)

        dest_dir = File.expand_path(opts[:dest])
        FileUtils.mkdir_p(dest_dir)

        dest_ift = IconFileTable.new
        dest_ifgt = IconFileGroupTable.new
        dest_ifgit = IconFileGroupItemTable.new

        dest_group = dest_ifgt.add(directory_path: dest_dir, prefix: source_group.prefix)
        copied_files = []

        source_group.icon_files.each do |icon_file|
          dest_path = File.join(dest_dir, File.basename(icon_file.file_path))
          FileUtils.cp(icon_file.file_path, dest_path)

          actual_sha256 = Digest::SHA256.file(dest_path).hexdigest
          raise Sha256VerificationError, "SHA256 mismatch for #{dest_path}" unless actual_sha256 == icon_file.sha256

          dest_icon = dest_ift.add(
            file_path: dest_path, sha256: actual_sha256,
            width: icon_file.width, height: icon_file.height
          )
          dest_ifgit.add(icon_file_group_id: dest_group.icon_file_group_id, icon_file_id: dest_icon.icon_file_id)
          dest_group.add_icon_file(dest_icon)
          copied_files << { source_path: icon_file.file_path, dest_path: dest_path, sha256_verified: true }
        end

        @copy_table.add(
          source_icon_file_group_id: source_group.icon_file_group_id,
          destination_icon_file_group_id: dest_group.icon_file_group_id,
          copied_at: Time.now
        )
        save_state

        output_copy_result(copied_files)
        0
      end

      def cmd_storage(args)
        sub = args.shift
        if sub == "save"
          opts = {}
          OptionParser.new { |o| o.on("--out FILE") { |v| opts[:out] = v } }.parse!(args)
          raise ArgumentError, "--out FILE is required" unless opts[:out]

          Storage.new(path: opts[:out]).save(serialize_state)
          puts @format == "json" ? JSON.generate({ saved: opts[:out] }) : "Saved to #{opts[:out]}"
          0
        else
          $stderr.puts "ERROR: unknown storage subcommand: #{sub}"
          2
        end
      end

      def cmd_history(args)
        sub = args.shift
        unless sub == "build"
          $stderr.puts "ERROR: unknown history subcommand: #{sub}"
          return 2
        end

        @snapshot_dirs.each do |std_id, sd|
          latest = sd.latest_individual_snapshot_directory
          next unless latest

          @global_table.update(
            scan_target_directory_id: std_id,
            individual_snapshot_directory_path: latest.directory_path
          )
        end
        save_state
        puts @format == "json" ? JSON.generate({ rebuilt: true }) : "GlobalIconFileGroupTable rebuilt"
        0
      end

      # ── Helpers ───────────────────────────────────────────────────

      def find_or_create_snapshot_dir(scan_target_directory_id)
        @snapshot_dirs[scan_target_directory_id] ||= SnapshotDirectory.new(
          snapshot_directory_id: scan_target_directory_id,
          directory_path: scan_target_directory_id.to_s,
          snapshot_table: SnapshotTable.new
        )
      end

      def group_scan_results(scan_results)
        groups = {}
        scan_results.each do |fr|
          dir = File.dirname(fr[:file_path])
          base = File.basename(fr[:file_path], ".*")
          prefix = base.sub(/[-_]?\d+[xX]\d+$/, "")
          prefix = base if prefix.empty?
          key = [dir, prefix]
          groups[key] ||= []
          groups[key] << fr
        end
        groups
      end

      def all_groups_from_global
        groups = []
        @global_table.registered_ids.each do |std_id|
          isd_path = @global_table.latest_snapshot_path(scan_target_directory_id: std_id)
          next unless isd_path

          sd = @snapshot_dirs[std_id]
          next unless sd

          latest_snapshot = sd.snapshot_table.latest
          next unless latest_snapshot

          isd = sd.find_individual_snapshot_directory(latest_snapshot.individual_snapshot_id)
          next unless isd

          isd.icon_file_group_table.instance_variable_get(:@entries).each do |group|
            groups << group
          end
        end
        groups
      end

      def find_group_by_id(group_id)
        all_groups_from_global.find { |g| g.icon_file_group_id == group_id }
      end

      # ── Output ────────────────────────────────────────────────────

      def output_scan_results(results)
        if @format == "json"
          puts JSON.generate(results.map { |r| { file_path: r[:file_path], sha256: r[:sha256], width: r[:width], height: r[:height] } })
        else
          puts "Scanned #{results.size} file(s):"
          results.each { |r| puts "  #{r[:file_path]} [#{r[:width]}x#{r[:height]}] #{r[:sha256]}" }
        end
      end

      def output_snapshot_created(snapshot, ifgt)
        if @format == "json"
          puts JSON.generate({ snapshot_id: snapshot.individual_snapshot_id, group_count: ifgt.size })
        else
          puts "Snapshot ##{snapshot.individual_snapshot_id} created at #{snapshot.created_at.iso8601}"
          puts "  #{ifgt.size} group(s) captured"
        end
      end

      def output_snapshot_show(snapshot, isd)
        if @format == "json"
          data = isd ? isd.icon_file_group_table.instance_variable_get(:@entries).map(&:to_h) : []
          puts JSON.generate({ snapshot_id: snapshot.individual_snapshot_id, groups: data })
        else
          puts "Snapshot ##{snapshot.individual_snapshot_id} (#{snapshot.created_at.iso8601})"
          if isd
            isd.icon_file_group_table.instance_variable_get(:@entries).each do |group|
              puts "  Group ##{group.icon_file_group_id}: #{group.prefix} (#{group.directory_path})"
              group.icon_files.each { |f| puts "    #{f.size_label} #{f.file_path}" }
            end
          end
        end
      end

      def output_group_list(groups)
        if @format == "json"
          puts JSON.generate({ count: groups.size, groups: groups.map(&:to_h) })
        else
          puts "#{groups.size} group(s):"
          groups.each do |g|
            mark = @current_selection == g.icon_file_group_id ? "*" : " "
            puts "#{mark} ##{g.icon_file_group_id}: #{g.prefix} [#{g.size_labels.join(", ")}] (#{g.directory_path})"
          end
        end
      end

      def output_copy_result(copied_files)
        if @format == "json"
          puts JSON.generate({ copied: copied_files })
        else
          puts "Copied #{copied_files.size} file(s):"
          copied_files.each { |f| puts "  #{f[:source_path]} -> #{f[:dest_path]} [SHA256 OK]" }
        end
      end
    end
  end
end
