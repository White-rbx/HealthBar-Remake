from pathlib import Path
import hashlib,json,sys
w=Path(__file__).resolve().parent.parent
m=json.load(open(w/'direct/original_provenance.json'))
o=Path(sys.argv[1]).read_bytes()
assert hashlib.sha256(o).hexdigest()==m['originalSHA256']
assert hashlib.sha1(b'blob '+str(len(o)).encode()+b'\0'+o).hexdigest()==m['originalBlob']
lines=o.decode().splitlines()
direct=(w/'direct-dist/Arcsen_QA.lua').read_bytes()
assert hashlib.sha256(direct).hexdigest()==m['directSHA256']
native=(w/'direct/original_native.lua').read_text().splitlines()
text=direct.decode()
matched=total=0
for span in m['spans']:
 a,b=span['originalStart'],span['originalEnd']
 assert hashlib.sha256(('\n'.join(lines[a-1:b])+'\n').encode()).hexdigest()==span['originalSHA256']
 if span['target']=='direct/original_native.lua':target=native
 else:
  key=span['target'].removesuffix(' direct section')
  start=text.index('-- Integrated feature: '+key+'\n')
  end=text.find('\n-- Integrated feature:',start+1)
  target=text[start:end if end!=-1 else len(text)].splitlines()
 assert len(span['linePairs'])==span['matchedLines']
 for old,new in span['linePairs']:assert lines[old-1].strip()==target[new-1].strip(),(old,new)
 total+=span['originalCodeLines'];matched+=span['matchedLines']
print(f'PASS | complete original Git blob and SHA-256 verified; {matched}/{total} noncomment source line matches across {len(m["spans"])} selected original spans')
