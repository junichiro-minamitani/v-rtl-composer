# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class VerilogObject
    include LogMessage

    def initialize(*itemList)
      itemList.each {|item| add(item)}
    end

    def add(item)
      if item.is_a?(Array) then
        item.each {|e| add(e)}
      elsif item.is_a?(Expression) then
        addExpression(item)
      elsif item.is_a?(LhsExpression) then
        addLhsExpression(item)
      elsif item.is_a?(VerilogToken) && item.match?(:identifier) then
        addIdentifier(item)
      elsif item.is_a?(Integer) then
        addInteger(item)
      elsif item then
        m = method("add#{item.class.name.split("::").last}")
        m.call(item)
      end
      self
    end

    def remove(item)
      if item.is_a?(Array) then
        item.each {|e| remove(e)}
      elsif item then
        m = method("remove#{item.class.name.split("::").last}")
        m.call(item)
      end
      self
    end

    def addIdentifier(e)
      setSourceFileName(e.fileName)
      setSourceLineNumber(e.lineNumber)
      addString(e.value)
    end

    def addString(e)
      @name = e
    end

    def setName(e)
      @name = e
    end

    def name
      @name
    end

    def setParent(p)
      @parent = p
    end

    def parent
      @parent
    end

    def setSourceFileName(n)
      @sourceFileName = n
    end

    def setSourceLineNumber(n)
      @sourceLineNumber = n
    end

    def sourceFileName
      @sourceFileName
    end

    def sourceLineNumber
      @sourceLineNumber
    end

    def getParentVerilogModule
      plink = self
      while plink && !plink.is_a?(VerilogModule) do
        plink = plink.parent
      end 
      return plink
    end

    def joinLines(txtbuf, minLines=8)
     if txtbuf.is_a?(Array) && txtbuf.length < minLines then
        return [tab(txtbuf.join(" ").sub(/^\s+/,"").gsub(/\s+/," "))]
     else
        return txtbuf
     end
    end

    @@indent = 0
    @@tabstop = 2

    def self.setTabStop(ts=2)
      @@tabstop = ts
    end

    def incIndentLevel
      @@indent += @@tabstop
    end

    def decIndentLevel
      @@indent -= @@tabstop
    end

    def setIndent(v)
      @@indent = v
    end

    def currentIndent
      @@indent
    end

    def tabStop
      @@tabstop
    end

    def tab(s="")
      " "*@@indent  + s.to_s
    end

    def flatten_s_array(text_array)
      result = []
      text_array.each do |text|
        if text.is_a?(Array) then
          result += flatten_s_array(text)
        else
          result.push(text)
        end
      end
      return result
    end

    def to_s_array(statement)
      if statement.is_a?(Array) then
        text = []
        statement.each {|p| text += to_s_array(p)}
        return text
      else
        text = statement.to_s 
        if text.is_a?(Array) then
          return flatten_s_array(text)
          #return text
        else
          return [text]
        end
      end
    end


    def addTailSemiColon(buf)
      if buf.instance_of?(Array) then
        if buf.length > 0 then
          buf.push(addTailSemiColon(buf.pop))
        else
          buf.push(";")
        end
        return buf
      else
        return "#{buf};"
      end
    end

    def verilogStatementToStringArray(statementList)
        text = []
        if statementList then
          last_class = nil
          newline = self.is_a?(VerilogBodyItems) & !self.is_a?(GenerateItems)
          unless statementList.is_a?(Array) then
            statementList = [statementList]
          end
          statementList.each do |p| 
            if last_class != p.class then
              text.push("") if newline
            end
            line = to_s_array(p)
            text += line

            if p.is_a?(VariableDeclaration) || p.is_a?(PortDeclaration) || p.is_a?(ContinuousAssignment) then
              addTailSemiColon(text)
            elsif p.is_a?(Instance) then
              addTailSemiColon(text)
              text.push("") if newline && line.length > 1
            elsif p.is_a?(AlwaysBlock) || p.is_a?(FunctionBlock) || p.is_a?(TaskBlock) || p.is_a?(GenerateBlock) then
              text.push("") if newline
            end

            last_class = p.class
          end
        end
        return text
    end


    def findObjectByPattern(fname, hashMap, pattern, getPattern=nil, &getObjName)
      return nil unless pattern && hashMap
      unless hashMap.is_a?(Hash) then
        raise VerilogImplementationError.new("#{self.class.to_s}.#{fname}(#{pattern}) argument hashMap type must be not Hash, class=#{hashMap.class.to_s}")
      end

      if getPattern.is_a?(Proc) then
        if pattern.is_a?(VerilogObjectArray) then
          newpattern = []
          pattern.each{|e| newpattern.push(getPattern.call(e))}
          pattern = newpattern
        else
          pattern = pattern.dup.map!{|e| getPattern.call(e)}
        end
      end

      if !getObjName && (pattern.is_a?(String) || pattern.is_a?(Symbol)) then
        return hashMap[pattern.to_s]
      elsif pattern.is_a?(String) || pattern.is_a?(Symbol) || pattern.is_a?(Regexp) then
        result = []
        hashMap.each do |key,obj|
          if getObjName then
            objName = getObjName.call(obj)
          else
            objName = obj.name
          end
          if (pattern.is_a?(String) || pattern.is_a?(Symbol)) && (objName.is_a?(String) || objName.is_a?(Symbol)) then
            result.push(obj) if pattern.to_s == objName.to_s
          elsif pattern.is_a?(Regexp) && (objName.is_a?(String) || objName.is_a?(Symbol)) then
            result.push(obj) if pattern =~ objName.to_s
          elsif objName.is_a?(Regexp) && (pattern.is_a?(String) || pattern.is_a?(Symbol)) then
            result.push(obj) if objName =~ pattern.to_s
          elsif objName
            raise VerilogImplementationError.new("#{self.class.to_s}.#{fname}(#{pattern}) invalid pattern class=#{pattern.class.to_s}, object class=#{objName.class.to_s}")
          end
        end
        return result
      elsif pattern.is_a?(VerilogObject) && pattern.name then
        if getObjName then
          objName = getObjName.call(pattern)
        else
          objName = pattern.name
        end
        if objName.is_a?(String) || objName.is_a?(Symbol) || objName.is_a?(Regexp) || objName.is_a?(Array) then
          return findObjectByPattern(fname, hashMap, objName)
        else
          raise VerilogImplementationError.new("#{self.class.to_s}.#{fname}(#{pattern}) invalid pattern class=#{objName.class.to_s}")
        end
      elsif pattern.is_a?(Array) || pattern.is_a?(VerilogObjectArray) then
        result = []
        pattern.each do |key|
          obj = findObjectByPattern(fname, hashMap, key)
          if obj.is_a?(Array) then
            result += obj
          else
            result.push(obj)
          end
        end
        return result
      else
        raise VerilogImplementationError.new("#{self.class.to_s}.#{fname}(#{pattern}) invalid pattern class=#{pattern.class.to_s}")
      end
    end

    def addVhdlToken(e)
      if e.match?(:identifier) then
        addIdentifier(e)
      else
        addVerilogToken(e)
      end
    end

    def to_verilog
      to_s
    end

    def vhdl(e)
      if e.is_a?(VerilogObject) then
        e.to_vhdl
      elsif e.is_a?(Array) then
        e.map{|s| vhdl(s)}.join(' ')
      else
        e
      end
    end

    def to_vhdl_array(statement)
      if statement.is_a?(Array) then
        text = []
        statement.each {|p| text += to_vhdl_array(p)}
        return text
      else
        text = vhdl(statement)
        if text.is_a?(Array) then
          return flatten_s_array(text)
        else
          return [text]
        end
      end
    end


    def vhdlStatementToStringArray(statementList)
        text = []
        if statementList then
          last_class = nil
          newline = self.is_a?(VerilogBodyItems) & !self.is_a?(GenerateItems)
          unless statementList.is_a?(Array) then
            statementList = [statementList]
          end
          statementList.each do |p| 
            if last_class != p.class then
              text.push("") if newline
            end
            line = to_vhdl_array(p)
            text += line

            if p.is_a?(VariableDeclaration) || p.is_a?(PortDeclaration) || p.is_a?(ContinuousAssignment) then
              addTailSemiColon(text)
            elsif p.is_a?(Instance) then
              addTailSemiColon(text)
              text.push("") if newline && line.length > 1
            elsif p.is_a?(AlwaysBlock) || p.is_a?(FunctionBlock) || p.is_a?(TaskBlock) || p.is_a?(GenerateBlock) then
              text.push("") if newline
            end

            last_class = p.class
          end
        end
        return text
    end
  end
end
