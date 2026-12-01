import pycdlib,os
iso=pycdlib.PyCdlib(); iso.new(interchange_level=4,joliet=3,vol_ident='SOFTARA_ESS')
for r,ds,fs in sorted(os.walk('disc')):
    rel=os.path.relpath(r,'disc').replace(os.sep,'/')
    if rel!='.': iso.add_directory('/'+rel,joliet_path='/'+rel)
    for f in sorted(fs):
        p=os.path.join(r,f); jr=('/'+rel if rel!='.' else '')+'/'+f
        iso.add_fp(open(p,'rb'),os.path.getsize(p),jr,joliet_path=jr)
iso.write('Softara-Essentials-Ed1.iso'); iso.close()
print('ISO bytes',os.path.getsize('Softara-Essentials-Ed1.iso'))
