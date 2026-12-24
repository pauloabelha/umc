import {defineConfig} from 'vite';
export default defineConfig({build:{rollupOptions:{input:{home:'index.html',simulator:'simulator/index.html',machine:'simulator/machine.html',logic:'simulator/logic.html',vtechLab:'research/vtech/lab/index.html',vtechCircuits:'research/vtech/lab/circuits.html',vtechGame:'research/vtech/lab/tic-tac-toe.html',vtechCPU:'research/vtech/lab/bit-cpu.html'}}}});
