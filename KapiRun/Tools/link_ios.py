"""Toggle the local device-only Unity export in the existing Loba project."""
import pathlib, re, subprocess, sys
base = pathlib.Path(__file__).resolve().parents[1]
host = base.parent/'ios/Loba.xcodeproj/project.pbxproj'
original = host.read_text()
prefix = 'F0CA000000000000000000'
lines = [line for line in original.splitlines(True) if prefix not in line]
project = ''.join(lines)
if '--remove' not in sys.argv:
    export = base/'Build/Metal'
    unity = (export/'Unity-iPhone.xcodeproj/project.pbxproj').read_text()
    assert (export/'Data/globalgamemanagers').exists() and 'KapiBridge.mm in Sources' in unity
    def guid(name, kind):
        return re.search(r'(\w{24}) /\* '+re.escape(name)+r' \*/ = \{\s*isa = '+kind,unity)[1]
    target = guid('UnityFramework','PBXNativeTarget')
    product = guid('UnityFramework.framework','PBXFileReference')
    def insert(anchor, new):
        global project
        assert anchor in project, anchor
        project = project.replace(anchor, anchor+'\n'+new.replace('@ID',prefix),1)
    insert('objects = {','''		@ID01 = {isa = PBXFileReference; lastKnownFileType = wrapper.pb-project; path = "../KapiRun/Build/Metal/Unity-iPhone.xcodeproj"; sourceTree = "<group>"; };
		@ID02 = {isa = PBXGroup; children = (@ID05, ); name = Products; sourceTree = "<group>"; };
		@ID03 = {isa = PBXContainerItemProxy; containerPortal = @ID01; proxyType = 1; remoteGlobalIDString = TARGET; remoteInfo = UnityFramework; };
		@ID04 = {isa = PBXContainerItemProxy; containerPortal = @ID01; proxyType = 2; remoteGlobalIDString = PRODUCT; remoteInfo = UnityFramework; };
		@ID05 = {isa = PBXReferenceProxy; fileType = wrapper.framework; path = UnityFramework.framework; remoteRef = @ID04; sourceTree = BUILT_PRODUCTS_DIR; };
		@ID06 = {isa = PBXTargetDependency; name = UnityFramework; targetProxy = @ID03; };
		@ID07 = {isa = PBXBuildFile; fileRef = @ID05; settings = {ATTRIBUTES = (CodeSignOnCopy, RemoveHeadersOnCopy, ); }; };
		@ID08 = {isa = PBXCopyFilesBuildPhase; buildActionMask = 2147483647; dstPath = ""; dstSubfolderSpec = 10; files = (@ID07, ); name = "Embed Unity"; runOnlyForDeploymentPostprocessing = 0; };
		@ID09 = {isa = PBXFileReference; lastKnownFileType = folder; path = "../KapiRun/Build/Metal/Data"; sourceTree = "<group>"; };
		@ID10 = {isa = PBXBuildFile; fileRef = @ID09; };'''.replace('= TARGET;', '= '+target+';').replace('= PRODUCT;', '= '+product+';'))
    insert('children = (','				@ID01,\n				@ID09,')
    insert('dependencies = (','				@ID06,')
    insert('/* Embed Foundation Extensions */,','				@ID08,')
    insert('productRefGroup = A10000000000000000000005 /* Products */;', '			projectReferences = ({ProductGroup = @ID02; ProjectRef = @ID01; }, );')
    insert('isa = PBXResourcesBuildPhase;\n			buildActionMask = 2147483647;\n			files = (','				@ID10,')
if project != original:
    tmp = host.with_suffix('.tmp')
    tmp.write_text(project)
    subprocess.run(['plutil','-lint',str(tmp)],check=True)
    tmp.replace(host)
