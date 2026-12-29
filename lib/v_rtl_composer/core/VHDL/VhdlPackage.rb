# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class VhdlPackage < VerilogObject
    include VerilogBodyItems

    def initialize(*items)
      super
      @vhdl_defined_type = VhdlDefinedType.create
      addStandardPackage
    end

    def vhdl_defined_type
      @vhdl_defined_type
    end

    def registerVhdlType(e)
      vhdl_defined_type.addType(e)
    end
    def findVhdlTypeByName(findPattern)
      @vhdl_defined_type && @vhdl_defined_type.findTypeByName(findPattern)
    end

    def addString(e)
      @name = e.downcase
      @@packageByName ||= {}
      unless old = @@packageByName[e.downcase] then
        @@packageByName[e.downcase] = self
      else
        printWarning( "Multiple package definition #{@name} at line #{old.sourceLineNumber} and #{e.sourceLineNumber} in file #{e.sourceFileName}")
      end
    end

    ## Search for VhdlPackage object(s) by String or Regexp
    ## pattern = String: returns a VhdlPackage object
    ## pattern = Regexp: returns an Array of VhdlPackage objects

    def self.findPackageByName(packageFindPattern)
      @@packageByName ||= {}
      if packageFindPattern.is_a?(String) then
        @@packageByName[packageFindPattern.downcase]
      elsif packageFindPattern.is_a?(Regexp) then
        result = []
        @@packageByName.each do |packageName, packageObj|
          if packageFindPattern =~ packageName then
            result.push(packageObj)
          end
        end
        return result
      else
        raise VhdlImplementationError.new("#{self.class}.findPackageByName() argument type must be String or Regexp")
      end
    end

    ## Search for VhdlPackage object(s) by String or Regexp
    ## s = String: returns a VhdlPackage object
    ## s = Regexp: returns an Array of VhdlPackage objects

    def self.find(s)
      VhdlPackage.findPackageByName(s)
    end

    def self.delete(s)
      @@packageByName ||= {}
      @@packageByName.delete(s)
    end


    def fileType
      :vhdl
    end

    def file_type? (*filetype_list)
      if filetype_list && !filetype_list.empty? then
        filetype_list.include?(:vhdl)
      else
        false
      end
    end

    def fileNameExtension
      ".vhd"
    end


    def addBuiltInType(e)
      @builtInTypeList ||= []
      @builtInTypeList.push(e)
    end

    def builtInTypeList
      @builtInTypeList || []
    end

    def addBuiltInFunction(e)
      addStatement(e)
    end

    def addVhdlAttributeParameterDeclaration(e)
      addStatement(e)
    end

    def addVhdlAttributeToolDirective(e)
      addStatement(e)
    end

    def addVhdlComponent(e)
      addStatement(e)
      super(e)
    end

    def to_vhdl
      text = []
      if vhdlLibraryList then
        vhdlLibraryList.each{|s| text.push(tab(s.to_vhdl))}
      end
      text.push("")
      text.push(tab("package #{@name} is"))
      incIndentLevel
      text += vhdlStatementToStringArray(@statementList)
      decIndentLevel
      text.push(tab("end package #{@name};"))
      return text
    end
  end


  class VhdlLibrary < VerilogObject
    def addString(e)
      @libraryList ||= []
      @libraryList.push(e)
    end

    def to_s
      to_vhdl
    end

    def to_vhdl
      "library #{@libraryList.join(',')};"
    end
  end

  class VhdlUse < VerilogObject
    def addString(e)
      @useList ||= []
      @useList.push(e)
    end

    def to_s
      to_vhdl
    end

    def to_vhdl
      "use #{@useList.join('.')};"
    end

    def getLibraryName
      @useList[0]
    end

    def getPackageName
      @useList[1]
    end

    def getFullPackageName
      @useList[0..1].join(".")
    end
  end
end
