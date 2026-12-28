import collections,concurrent.futures,hashlib,json,pathlib,re,sys,time,traceback
import os
ROOT=pathlib.Path(os.environ["FILD_OUTPUT"]);sys.path.insert(0,os.environ["WRUH_SOURCE"])
import angr
from extractor.binary_census import _candidate_manifest
from extractor.binary_cfg import build_static_cfg
from extractor.binary_inventory import PinnedBinary
from extractor.fresh import FreshFunction,extract_fresh_function
BIN=pathlib.Path(os.environ["FILD_BINARY"])
DISC=pathlib.Path(os.environ["FILD_DISCOVERY"])
EXPECTED='210c36c5e6474e3cff30a2df2da3cef8ad7fd7c4112e597ba8b33ed7fdd92842'
def category(m):
 for k,t in [('bvsrem','bvsrem'),('bvsgt','bvsgt'),('psadbw','psadbw'),('selector','selector domain'),('extent','leaves its extent'),('yield','Ijk_Yield'),('nodecode','Ijk_NoDecode'),('sigtrap','Ijk_SigTRAP')]:
  if t in m:return k
 return None
project=None;discovered=None;symbols=None
def init():
 global project,discovered,symbols
 project=angr.Project(str(BIN),auto_load_libs=False);obj=project.loader.main_object;symbols=collections.defaultdict(list)
 for s in obj.symbols:
  if getattr(getattr(s,'type',None),'name','')=='TYPE_FUNCTION' and not getattr(s,'is_import',False) and int(getattr(s,'size',0))>0:symbols[int(s.rebased_addr)-int(obj.mapped_base)].append(s)
 discovered={c['id']:c for c in json.loads(DISC.read_text())['candidates']}
def run(row):
 start=time.monotonic();c=row['candidate'];name=c['id'];rel=int(c['relativeAddress']);out={'id':name,'symbol':c.get('symbol'),'category':category(row['message']),'previousMessage':row['message'],'revision':REV}
 try:
  obj=project.loader.main_object;item=discovered.get(name);matches=symbols.get(rel,[])
  if item and item.get('identityBasis')=='cfgfast':
   ranges=item['recoveredBlocksRelativeToImage']; assert min(a for a,n in ranges)==rel
   candidate={'id':name,'address':int(obj.mapped_base)+rel,'size':max(a+n for a,n in ranges)-rel,'symbol':c.get('symbol') or name,'identity_basis':'cfgfast','block_ranges':ranges}
  elif matches:
   s=sorted(matches,key=lambda s:(-int(s.size),str(s.name)))[0];candidate={'id':name,'address':int(s.rebased_addr),'size':int(s.size),'symbol':str(s.name),'identity_basis':'symbol'}
  else:raise ValueError('no saved discovery ranges or matching function symbol')
  manifest=_candidate_manifest(project,EXPECTED,BIN,EXPECTED,candidate);
  # Decode all eight entries in the exact compiled, masked relative table.
  # These are discovery seeds only; Wruh retains the symbolic target semantics.
  tables={0x3a6340:(0x7a6391,0xfada54),0x3a8ee0:(0x7a8f2c,0xfadacc)}
  if rel in tables:
   site,base=tables[rel];raw=project.loader.memory.load(base,32)
   targets=sorted({base+int.from_bytes(raw[i:i+4],'little',signed=True) for i in range(0,32,4)})
   manifest['indirect_jumps']={name:[{'address':site,'targets':targets}]}
   (ROOT/f'{name}-table.json').write_text(json.dumps({'site':site,'base':base,'bytes':raw.hex(),'targets':targets},indent=2)+'\n')
  p=PinnedBinary(BIN,manifest,project)
  out['stage']='cfg';cfg=build_static_cfg(p);out['blocks']=len(cfg['roots'][name]['blocks']);out['stage']='extraction';f=extract_fresh_function(p,cfg,name);model=f.canonical_json();assert FreshFunction.from_data(json.loads(model)).canonical_json()==model
  path=ROOT/'artifacts'/f'{name}.json';path.write_bytes(model);out.update(status='success',stage='complete',occurrences=len(f.occurrences),edges=len(f.local_edges),artifact=str(path),artifactSha256=hashlib.sha256(model).hexdigest())
 except Exception as e:out.update(status='failure',exceptionType=type(e).__name__,message=str(e),traceback=traceback.format_exc(limit=12))
 out['elapsedSeconds']=round(time.monotonic()-start,3);return out
REV="8072f6cc0aececa4bfa94fe2b441cd7581911a55"
if __name__ == "__main__":
 ROOT.mkdir(exist_ok=True); (ROOT / "artifacts").mkdir(exist_ok=True)
 assert hashlib.sha256(BIN.read_bytes()).hexdigest() == EXPECTED
 init()
 rows=[(0x3a8ee0,"parts128_uncanon_normal.constprop.0"),(0x3a6340,"parts64_uncanon_normal")]
 for addr,symbol in rows:
  result=run({"candidate":{"id":f"fn_{addr:016x}","relativeAddress":addr,"symbol":symbol},"message":"FILD reference dependency"})
  with (ROOT/"results.jsonl").open("a") as out: out.write(json.dumps(result)+"\n")
  print(json.dumps(result),flush=True)
