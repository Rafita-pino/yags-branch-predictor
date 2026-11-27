#!/bin/bash

inst=100000000
lat_fc=300		# memory access latency (<first_chunk> <inter_chunk>)
lat_ic=2
busWidth=32		# memory access bus width (in bytes)

PHTs=("8" "32" "128" "512" "2048")
bpreds=("gshare" "gselect")

for bpred in "${bpreds[@]}"; do
	results="/home/milax/AC/p2/results/$bpred"
	if [ "$bpred" = "gshare" ]; then
		xor="1"
	elif [ "$bpred" = "gselect" ]; then
		xor="0"
	fi

		for PHT in "${PHTs[@]}"; do
			log2_PHT=$(echo "$PHT" | awk '{print int(log($1)/log(2) + 0.5)}')
			
			#ammp test
			out="_IPC_PERC_AMMP.out"
			cd /lib/specs2000/ammp/data/ref

				sim-outorder -fastfwd $inst -max:inst $inst \
					-redir:sim "$results/ammp.txt" \
					-bpred "2lev" \
					-bpred:"2lev" "1" $PHT $log2_PHT $xor \
					-mem:lat $lat_fc $lat_ic \
					-mem:width $busWidth \
					../../exe/ammp.exe < ammp.in > ammp.out 2> ammp.err
					
			if [ "$PHT" -eq 8 ]; then
				echo "$PHT:" > "$results/$out"
			else
				echo "$PHT:" >> "$results/$out"
			fi
			grep 'sim_IPC' "$results/ammp.txt" >> "$results/$out"
			grep "bpred_2lev.bpred_dir_rate" "$results/ammp.txt" >> "$results/$out"
			echo "" >> "$results/$out"
		    echo "AMMP test finished for $PHT"

			#applu test
			out="_IPC_PERC_APPLU.out"
			cd /lib/specs2000/applu/data/ref

				sim-outorder -fastfwd $inst -max:inst $inst \
					-redir:sim "$results/applu.txt" \
					-bpred "2lev" \
					-bpred:"2lev" 1 $PHT $log2_PHT $xor \
					-mem:lat $lat_fc $lat_ic \
					-mem:width $busWidth \
					../../exe/applu.exe < applu.in >applu.out 2> applu.err

			if [ "$PHT" -eq 8 ]; then
				echo "$PHT:" > "$results/$out"
			else
				echo "$PHT:" >> "$results/$out"
			fi
			grep 'sim_IPC' "$results/applu.txt" >> "$results/$out"
			grep "bpred_2lev.bpred_dir_rate" "$results/applu.txt" >> "$results/$out"
			echo "" >> "$results/$out"
		    echo "APPLU test finished for $PHT"

			#eon test
			out="_IPC_PERC_EON.out"
			cd /lib/specs2000/eon/data/ref


				sim-outorder -fastfwd $inst -max:inst $inst \
					-redir:sim "$results/eon.txt" \
					-bpred "2lev" \
					-bpred:"2lev" 1 $PHT $log2_PHT $xor \
					-mem:lat $lat_fc $lat_ic \
					-mem:width $busWidth \
					../../exe/eon.exe chair.control.cook chair.camera chair.surfaces chair.cook.ppm ppm pixels_out.cook > cook_log.out 2> cook_log.err

			if [ "$PHT" -eq 8 ]; then
				echo "$PHT:" > "$results/$out"
			else
				echo "$PHT:" >> "$results/$out"
			fi
			grep 'sim_IPC' "$results/eon.txt" >> "$results/$out"
			grep "bpred_2lev.bpred_dir_rate" "$results/eon.txt" >> "$results/$out"
			echo "" >> "$results/$out"
		    echo "EON test finished for $PHT"

			#equake test
			out="_IPC_PERC_EQUAKE.out"
			cd /lib/specs2000/equake/data/ref

				sim-outorder -fastfwd $inst -max:inst $inst \
					-redir:sim "$results/equake.txt" \
					-bpred "2lev" \
					-bpred:"2lev" 1 $PHT $log2_PHT $xor \
					-mem:lat $lat_fc $lat_ic \
					-mem:width $busWidth \
					../../exe/equake.exe < inp.in > inp.out 2> inp.err

			if [ "$PHT" -eq 8 ]; then
				echo "$PHT:" > "$results/$out"
			else
				echo "$PHT:" >> "$results/$out"
			fi
			grep 'sim_IPC' "$results/equake.txt" >> "$results/$out"
			grep "bpred_2lev.bpred_dir_rate" "$results/equake.txt" >> "$results/$out"
			echo "" >> "$results/$out"
		    echo "EQUAKE test finished for $PHT"

			#vpr test
			out="_IPC_PERC_VPR.out"
			cd /lib/specs2000/vpr/data/ref

				sim-outorder -fastfwd $inst -max:inst $inst \
					-redir:sim "$results/vpr.txt" \
					-bpred "2lev" \
					-bpred:"2lev" 1 $PHT $log2_PHT $xor \
					-mem:lat $lat_fc $lat_ic \
					-mem:width $busWidth \
					../../exe/vpr.exe net.in arch.in place.out dum.out -nodisp -place_only -init_t 5 -exit_t 0.005 -alpha_t 0.9412 -inner_num 2 > place_log.out 2> place_log.err

			if [ "$PHT" -eq 8 ]; then
				echo "$PHT:" > "$results/$out"
			else
				echo "$PHT:" >> "$results/$out"
			fi
			grep 'sim_IPC' "$results/vpr.txt" >> "$results/$out"
			grep "bpred_2lev.bpred_dir_rate" "$results/vpr.txt" >> "$results/$out"
			echo "" >> "$results/$out"
		    echo "VPR test finished for $PHT"

			echo "size $PHT finished"
		done
done
