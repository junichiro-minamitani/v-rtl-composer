# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.


module VRtlComposer
  class LhsExpression < VerilogObject
    def add(item)
      if item.is_a?(LhsVariable) then
        addLhsVariable(item)
      else
        super(item)
      end
    end

    def self.convert(vref)
      if vref.is_a?(VariableReference) then
        obj = LhsVariable.new
        obj.copyVariableReference(vref)
        return obj
      elsif vref.is_a?(BitConcatenation) then
        obj = LhsBitConcatenation.new
        obj.copyBitConcatenation(vref)
        return obj
      elsif vref.is_a?(LhsVariable) then
        return vref
      else
        raise VerilogImplementationError.new("can not convert to LhsExpression: #{vref}")
      end
    end

  end

  class LhsVariable < LhsExpression
    include VariableAccess
    include VariableCommon
    include Connectable
    include Groupable

    def addLhsBitSelector(e)
      addBitSelectorCommon(e)
    end

    def addLhsElementSelector(e)
      addElementSelectorCommon(e)
    end

    def copyVariableReference(e)
      @name = e.name
      if bitSelector = e.bitSelector then
        add(LhsBitSelector.new(bitSelector))
      end
      if elementSelectorList = e.elementSelector then
        elementSelectorList.each{|elementSelector| add(LhsElementSelector.new(elementSelector))}
      end
      setSourceFileName(e.sourceFileName)
      setSourceLineNumber(e.sourceLineNumber)
      self
    end

    def drive?
      true
    end

    def expand(env)
      newobj = LhsVariable.new(@name)
      newobj.add(@bitSelect.expand(env)) if @bitSelect
      if @elementSelectList then
        @elementSelectList.each {|e| newobj.add(e.expand(env))}
      end
      newobj.setSourceFileName(sourceFileName)
      newobj.setSourceLineNumber(sourceLineNumber)
      return newobj
    end

    def propergateGroup(group)
      setGroup(group)
      @bitSelect.propergateGroup(group) if @bitSelect
      if @elementSelectList then
        @elementSelectList.each {|e| e.propergateGroup(group)}
      end
    end


  end


  class LhsBitConcatenation < LhsExpression
    def addLhsVariable(e)
      @variableList ||= []
      @variableList.push(e)
    end

    def addWireArray(wireArray)
      wireArray.each do |e| 
        add(LhsVariable.new(e.name))
      end
    end

    def addRegArray(regArray)
      regArray.each do |e| 
        add(LhsVariable.new(e.name))
      end
    end

    def addModulePortArray(modPortArray)
      modPortArray.each do |e| 
        add(LhsVariable.new(e.name))
      end
    end

    def copyBitConcatenation(e)
      e.expressionList.each do |vref| 
        if vref.is_a?(VariableReference) then
          add(LhsVariable.new.copyVariableReference(vref))
        else
          raise VerilogImplemenationError.new("can not convert to LhsExpression: #{e}")
        end
      end
      self
    end

    def to_s
      "{#{@variableList && @variableList.join(',')}}"
    end

    def expand(env)
      newobj = LhsBitConcatenation.new
      if @variableList then
        @variableList.each {|v| newobj.add(v.expand(env))}
      end
      return newobj
    end

    def bitWidth(env)
      totalWidth = 0
      @variableList && @variableList.each {|e| totalWidth += e.bitWidth(env)}
      return totalWidth
    end

    def makeConnection(topmodule)
      if @variableList then
        @variableList.each do |v| 
          v.makeConnection(topmodule) if v
        end
      end
    end

    def connectedNet
      connectList = []
      if @variableList then
        @variableList.each do |v| 
          if v then
            net = v.connectedNet 
            if net.is_a?(Array) then
              connectList += net
            elsif net then
              connectList.push(net)
            end
          end
        end
      end
      return connectList
    end

    def propergateGroup(group)
      if @variableList then
        @variableList.each do |v| 
          v.propergateGroup(group) if v
        end
      end
    end

    def setContinuousAssignment
      if @variableList then
        @variableList.each do |v| 
          v.setContinuousAssignment if v
        end
      end
    end

    def setProceduralAssignment
      if @variableList then
        @variableList.each do |v| 
          v.setProceduralAssignment if v
        end
      end
    end

    def setInstanceOutputPort
      if @variableList then
        @variableList.each do |v| 
          v.setInstanceOutputPort if v
        end
      end
    end

    def setParentAlwaysBlock(e)
      if @variableList then
        @variableList.each do |v| 
          v.setParentAlwaysBlock(e) if v
        end
      end
    end

    def duplication
      newobj = LhsBitConcatenation.new
      @variableList.each {|v| newobj.add(v.duplicate)} if @variableList
      return newobj
    end
  end


  class LhsBitSelector < VerilogObject
    include BitRangeBase
    include Allow1bitRange
  end

  class LhsElementSelector < VerilogObject
    include BitRangeBase
    include Allow1bitRange
  end
end
