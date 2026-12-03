# frozen_string_literal: true

require 'action_view'

begin
  require 'rabl' # use rabl gem if it's available
rescue LoadError
  # rabl is optional; gon.rabl raises a clear error in parse_rabl when it is missing
end

class Gon
  module Rabl
    class << self
      def handler(args, global = false)
        options = parse_options_from args, global
        raise 'You should provide :template when use rabl with global variables' if global && !options[:template]

        data = parse_rabl \
          Gon::EnvFinder.template_path(options, 'rabl'),
          Gon::EnvFinder.controller_env(options),
          options[:locals]

        [data, options]
      end

      private

      def parse_rabl(rabl_path, controller, locals)
        raise 'rabl must be required in order to use gon.rabl' unless defined? ::Rabl

        locals ||= {}
        source = File.read(rabl_path)
        include_helpers
        rabl_engine = ::Rabl::Engine.new(source, format: 'json', template: rabl_path)
        output = rabl_engine.render(controller, locals)
        JSON.parse(output)
      end

      def parse_options_from(args, global)
        if old_api? args
          unless global
            text =  +'[DEPRECATION] view_path argument is now optional. '
            text << 'If you need to specify it, '
            text << "please use gon.rabl(:template => 'path')"
            warn text
          end

          args.extract_options!.merge(template: args[0])
        elsif new_api? args
          args.first
        else
          {}
        end
      end

      def include_helpers
        return if ::Rabl::Engine.include? ::ActionView::Helpers

        ::Rabl::Engine.include ::ActionView::Helpers
      end

      def old_api?(args)
        args.first.is_a? String
      end

      def new_api?(args)
        args.first.is_a? Hash
      end
    end
  end
end
