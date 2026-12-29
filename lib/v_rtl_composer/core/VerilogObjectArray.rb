# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class VerilogObjectArray

    def initialize(type, argumentArray, nameGenerator)
      if type == :duplicate then
        argumentArray.each do |orig|
          newobj = orig.dup
          newobj.setName(nameGenerator.call(orig)) if nameGenerator.is_a?(Proc)
          push(newobj)
        end
      elsif argumentArray.is_a?(Array) || argumentArray.is_a?(VerilogObjectArray) then
        createObjectArray(type, argumentArray, nameGenerator)
      elsif argumentArray.is_a?(VerilogObject) || argumentArray.is_a?(String) || argumentArray.is_a?(Symbol) || argumentArray.is_a?(Integer) then
        createObjectArray(type, [argumentArray], nameGenerator)
      elsif argumentArray then
        raise VerilogImplementationError.new("#{self.class.to_s}: argument must be VerilogObject Array, argument=#{argumentArray.to_s}(#{argumentArray.class})")
      end
    end

    def createObjectArray(type, argumentArray, nameGenerator)
      argumentArray.each do |element|
        if element.is_a?(Array) then
          obj = type.new
          obj.add(element)
        elsif element.is_a?(type) then
          obj = element
        elsif element.is_a?(Reg) && type == Wire then
          obj = element
        elsif element.is_a?(VhdlSignal) then
          obj = element
        elsif element.is_a?(VerilogObject) then
          obj = type.new(element)
        elsif element.nil? then
          obj = nil
        else
          raise VerilogImplementationError.new("#{self.class.to_s}: argument array element type error, argument=#{argumentArray.to_s}, element=#{element.to_s}(#{element.class})")
        end

        if obj.is_a?(VerilogObject) && nameGenerator.is_a?(Proc) then
          case nameGenerator.arity
          when 0
            new_name = nameGenerator.call
          when 1
            new_name = nameGenerator.call(obj)
          else
            new_name = nameGenerator.call(obj, obj.parent)
          end
          obj.setName(new_name)
        end
        push(obj)
      end
    end

    def connect(item)
      m = method("connect#{item.class.name.split("::").last}")
      m.call(item)
    end

    def each(&block)
      if @objectArray && block then
        @objectArray.each {|obj| block.call(obj)}
      end
    end

    def each_with_index(&block)
      if @objectArray && block then
        @objectArray.each_with_index {|obj, index| block.call(obj, index)}
      end
    end

    def map(&block)
      if @objectArray && block then
        @objectArray.map {|obj| block.call(obj)}
      end
    end

    def push(e)
      @objectArray ||= []
      @objectArray.push(e)
    end

    def length
      if @objectArray then
        @objectArray.length
      else
        0
      end
    end

    def get(i)
      @objectArray[i]
    end

    def lengthCheck(argument)
      if length != argument.length then
        raise VerilogImplementationError.new("#{self.class.to_s}: argument length must be equal: #{to_s}(#{length}), but argument=#{argument}(#{argument.length})")
      end
    end

    def nameCheck(argument)
      length.times do |i| 
        if get(i).name != argument.get(i).name then
          raise VerilogImplementationError.new("#{self.class.to_s}: names of ModulePort vs Wire must be equal: #{get(i).name}(#{get(i).class}), #{argument.get(i).name}(#{argument.get(i).class})")
        end
      end
    end

    def to_s
      "#<#{self.class.to_s}: [#{@objectArray && @objectArray.join(',')}]>"
    end

    def all_nil?
      each do |item|
        if item then
          return false
        end
      end
      return true
    end

    def setNameByNetArray(netArray, &nameGenerator)
      if self.class == ModulePortArray || self.class == InstancePortArray then
        length.times do |i|
          port = get(i)
          net = netArray.get(i)
          if (port.is_a?(InstancePort) || port.is_a?(ModulePort)) && (net.is_a?(Wire) || net.is_a?(Reg)) then
            if nameGenerator then
              port.setName(nameGenerator.call(net))
            else
              port.setName(net.name)
            end
          elsif port && net then
            ng = ", nameGenerator=#{nameGenerator}" if nameGenerator
            raise VerilogImplementationError.new("#{self.class.to_s}.setNameByNetArray: can not change port=#{port}(#{port.class}), net=#{net}(#{net.class})#{ng}")
          end
        end
      else
        raise VerilogImplementationError.new("#{self.class.to_s}.setNameByNetArray: can not support ")
      end
    end
  end

  ## Array of ModulePort objects
  ## Only performs name checks against Wire and Reg

  class ModulePortArray < VerilogObjectArray

    def initialize(argumentArray, &nameGenerator)
      if argumentArray.is_a?(ModulePortArray) then
        super(:duplicate, argumentArray, nameGenerator)
      else
        super(ModulePort, argumentArray, nameGenerator)
      end
    end

    def connectWireArray(array)
      lengthCheck(array)
      nameCheck(array)
    end

    def connectRegArray(array)
      lengthCheck(array)
      nameCheck(array)
    end
  end

  ## Array of InstancePort objects

  class InstancePortArray < VerilogObjectArray

    def initialize(argumentArray, &nameGenerator)
      if argumentArray.is_a?(InstancePortArray) then
        super(:duplicate, argumentArray, nameGenerator)
        # Clear connected nets copied from the original instance ports
        each{|port| port.disconnect}
      else
        super(InstancePort, argumentArray, nameGenerator)
      end
    end

    def connectExpressionArray(array)
      lengthCheck(array)
      length.times do |i| 
        instancePort = get(i)
        expression = array.get(i)
        if instancePort.is_a?(InstancePort) && expression.is_a?(Expression) then
          unless instancePort.expression then
            instancePort.add(expression) 
          else
            raise VerilogImplementationError.new("#{self.class}.connect: instance '#{instancePort.parent.name}' port '#{instancePort}' already have connection, but try to connect '#{expression}' (duplicate connection)")
          end
        elsif instancePort && expression then
          raise VerilogImplementationError.new("#{self.class.to_s}: can not connect port=#{instantPort}(#{instantPort.class}), expression=#{expression}(#{expression.class}),")
        end
      end
    end

    def changeDirection
      each {|port| port.changeDirection}
    end

    # Added for multi-instance support (4/15)

    def add(srcInstPortArray)
      if srcInstPortArray.is_a?(InstancePortArray) || srcInstPortArray.is_a?(Array) then
        srcInstPortArray.each do |srcInstPort|
          push(srcInstPort)
        end
      else
        raise VerilogImplementationError.new("#{self.class.to_s}: argument must be InstancePortArray, argument=#{srcInstPortArray.to_s}(#{srcInstPortArray.class})")
      end
    end
  end

  ## Array of net declarations
  ## Generates wire/reg declarations from InstancePort or ModulePort

  class WireArray < VerilogObjectArray
    def initialize(argumentArray, &nameGenerator)
      if argumentArray.is_a?(WireArray) then
        super(:duplicate, argumentArray, nameGenerator)
      else
        super(Wire, argumentArray, nameGenerator)
      end
    end
  end


  class RegArray < VerilogObjectArray
    def initialize(argumentArray, &nameGenerator)
      if argumentArray.is_a?(RegArray) then
        super(:duplicate, argumentArray, nameGenerator)
      else
        super(Reg, argumentArray, nameGenerator)
      end
    end
  end

  ## Array of expressions connected to InstancePorts
  ## Normal:       netArray.length=N, instanceArray.length=1, portArray.length=N -> N
  ## Bit-slicing:  netArray.length=1, instanceArray.length=N, portArray.length=N -> N

  class ExpressionArray < VerilogObjectArray

    def initialize(netArray, portArray, &expressionGenerator)

      if netArray.length == 0 || portArray.length % netArray.length != 0 then
        raise VerilogImplementationError.new("#{self.class.to_s}: length mismatch, net=#{netArray.length}, port=#{portArray.length}. port number must be multiple of net number")
      end

      if portArray.is_a?(VerilogObjectArray) || portArray.is_a?(Array) then
        portArray.length.times do |i|

          if netArray.is_a?(VerilogObjectArray) then
            net = netArray.get(i % netArray.length)
          elsif netArray.is_a?(Array) then
            net = netArray[i % netArray.length]
          else
            net = netArray
          end

          if net then
            if expressionGenerator.is_a?(Proc) then
              port = portArray.get(i)
              instance = port.parent

              case expressionGenerator.arity
              when 0
                expressionString = expressionGenerator.call
              when 1
                expressionString = expressionGenerator.call(net)
              when 2
                expressionString = expressionGenerator.call(net, instance)
              else
                expressionString = expressionGenerator.call(net, instance, port)
              end

              unless expressionString.is_a?(String) then
                raise VerilogImplementationError.new("#{self.class.to_s}: expressionGenerator block must return string type: #{expressionString.to_s}(#{expressionString.class})")
              end

            elsif net.is_a?(String) then
              expressionString = net

            elsif net.is_a?(Integer) then
              expressionString = net.to_s

            elsif net.is_a?(VerilogObject) then
              expressionString = net.name

            else
              raise VerilogImplementationError.new("#{self.class.to_s}: wrong argument type: #{netArray}(#{netArray.class})")
            end

            verilog = VerilogSyntaxRule.new
            obj = verilog.parseExpression(expressionString)
            push(obj)
          else
            push(nil)
          end
        end
      else
        raise VerilogImplementationError.new("#{self.class.to_s}: argument must be VerilogObject Array, net=#{netArray.to_s}(#{netArray.class})")
      end
    end

    def addVhdlMemberArray(memberArray)
      each_with_index do |element,i|
        if member = memberArray.get(i) then
          element.add(member)
        end
      end
    end
  end


  ## Array of multiple Instance objects

  class InstanceArray < VerilogObjectArray
    def initialize(argumentArray)
      if argumentArray.is_a?(Array) then
        argumentArray.each do |element|
          if element.is_a?(Instance) then
            push(element)
          elsif element.nil? then
            push(nil)
          else 
            raise VerilogImplementationError.new("#{self.class.to_s}: argument array element type error, argument=#{argumentArray.to_s}, element=#{element.to_s}(#{element.class})")
          end
        end
      elsif argumentArray.is_a?(Instance) then
        push(argumentArray)
      elsif argumentArray
        raise VerilogImplementationError.new("#{self.class.to_s}: argument must be Array of Instance, argument=#{argumentArray.to_s}(#{argumentArray.class})")
      end
    end


    def findPortByNameCommon(methodName, name, &getPattern)
      result = []
      each do |inst| 
        if inst then 
          findPortByName = inst.method(methodName)
          ports = findPortByName.call(name, &getPattern) 
          if ports.is_a?(Array) then
            result += ports
          else
            result.push(ports)
          end
        else 
          result.push(nil) 
        end 
      end
      return result
    end

    def findPortByName(name, &getPattern)
      findPortByNameCommon(:findPortByName, name, &getPattern)
    end

    def findInputPortByName(name, &getPattern)
      findPortByNameCommon(:findInputPortByName, name, &getPattern)
    end

    def findOutputPortByName(name, &getPattern)
      findPortByNameCommon(:findOutputPortByName, name, &getPattern)
    end

    ## One-to-one mapping between each instance and each port

    def add(instancePortArray)
      if instancePortArray.is_a?(InstancePortArray) then
        length.times do |i|
          inst = get(i)
          port = instancePortArray(i)
          if inst.is_a?(Instance) && port.is_a?(InstancePort) then
            inst.add(port)
          elsif inst && port then
            raise VerilogImplementationError.new("#{self.class.to_s}: argument must be InstancePortArray, argument=#{instancePortArray.to_s}(#{instancePortArray.class})")
          end
        end
      else
        raise VerilogImplementationError.new("#{self.class.to_s}: argument must be InstancePortArray, argument=#{instancePortArray.to_s}(#{instancePortArray.class})")
      end
    end

  end

  class VhdlMemberArray < VerilogObjectArray
    def initialize(argument)
      if argument.is_a?(String) then
        @objectArray = [VhdlMember.new(argument)]
      elsif argument.is_a?(Array) then
        @objectArray = argument.map{|e| VhdlMember.new(e)}
      end
    end
  end
end
