"""Run the regression suite and verify each stdout against the bundled record."""
from pathlib import Path
import sys, subprocess, difflib
def main():
    if not __debug__:raise RuntimeError("Assertions required. Omit -O.")
    root=Path(__file__).resolve().parent
    for name,log in [('run_checks','replay'),('review_schedules','test_schedules'),
                     ('review_monitor','test_monitor'),('review_flags','test_flags'),
                     ('monitor_projection','test_projection'),('component_checks','test_components'),
                     ('spacing','test_spacing')]:
        print('Checking',name,flush=True)
        result=subprocess.run([sys.executable,str(root/(name+'.py'))],capture_output=True,text=True)
        if result.returncode:
            print(result.stderr)
            raise RuntimeError(name)
        record=(root/(log+'.txt')).read_text()
        if result.stdout!=record:
            print(''.join(difflib.unified_diff(record.splitlines(True),result.stdout.splitlines(True))))
            raise RuntimeError('Transcript mismatch')
    print('All seven transcripts match.')
if __name__=='__main__':main()
