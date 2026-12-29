# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class FileListParser
    HDL_EXTENSIONS = %w[.v .sv .vhd .vhdl].freeze

    def initialize(env: ENV)
      @env = env
    end

    def parse(flist_path)
      result = {
        files: [],
        library_files: [],
        include_dirs: []
      }
      parse_into(flist_path, result)
      result
    end

    def self.collect_dir_hdl_files(dir)
      files = []
      HDL_EXTENSIONS.each do |ext|
        Dir.glob(File.join(dir, "*#{ext}")).sort.each { |fname| files << fname }
      end
      files
    end

    private

    def parse_into(fname, result)
      return unless File.exist?(fname)

      base_dir = File.dirname(File.expand_path(fname))
      File.foreach(fname) do |raw_line|
        line = raw_line.sub(%r{^\s*//.*$}, "").strip
        next if line.empty?

        line = expand_env(line)

        if (m = line.match(/\A-f\s+(\S+)\z/))
          nested = resolve_path(m[1], base_dir)
          parse_into(nested, result)
        elsif (m = line.match(/\A-v\s+(\S+)\z/))
          result[:files] << resolve_path(m[1], base_dir)
        elsif (m = line.match(/\A-y\s+(\S+)\z/))
          lib_dir = resolve_path(m[1], base_dir)
          result[:library_files].concat(self.class.collect_dir_hdl_files(lib_dir))
        elsif (m = line.match(/\A\+incdir\+([^\s]+)\z/))
          m[1].split("+").each do |inc|
            next if inc.empty?

            result[:include_dirs] << resolve_path(inc, base_dir)
          end
        elsif line.start_with?("+libext+")
          # Library extensions are fixed to .v, .sv, .vhd, .vhdl
          next
        else
          result[:files] << resolve_path(line, base_dir)
        end
      end
    end

    def expand_env(str)
      return str unless str.include?("$")

      str.gsub(/\$(?:\{(\w+)\}|(\w+))/) do
        var = Regexp.last_match(1) || Regexp.last_match(2)
        @env[var] || ""
      end
    end

    def resolve_path(path, base_dir)
      return File.expand_path(path) if path.start_with?("/")

      rel_to_flist = File.expand_path(path, base_dir)
      return rel_to_flist if File.exist?(rel_to_flist)

      File.expand_path(path)
    end
  end
end
