// Command measure runs the same commands with biopsy and with apkanalyzer, one process at a time,
// and prints the median time, the highest memory use and the cores in use as a Markdown table.
//
//	go run ./cmd/measure -apkanalyzer PATH small.apk large.apk
package main

import (
	"flag"
	"fmt"
	"io"
	"log"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"slices"
	"strings"
	"syscall"
	"time"
)

var commands = []string{
	"apk summary",
	"files list",
	"manifest print",
	"dex references",
	"dex packages",
	"apk download-size",
}

type result struct {
	time   time.Duration
	memory int64
	// cores is the processor time divided by the time that passed.
	cores float64
}

func main() {
	log.SetFlags(0)
	biopsy := flag.String("biopsy", "./biopsy", "path of biopsy")
	apkanalyzer := flag.String("apkanalyzer", "apkanalyzer", "path of apkanalyzer")
	runs := flag.Int("runs", 10, "runs per command, after one that is not counted")
	only := flag.String("command", "", "measure this command instead of the usual ones")
	flag.Parse()
	if flag.NArg() == 0 || *runs < 1 {
		log.Fatal("usage: measure [-biopsy PATH] [-apkanalyzer PATH] [-runs N] [-command TEXT] APK...")
	}
	if *only != "" {
		commands = []string{*only}
	}
	fmt.Println("| APK | Command | biopsy | apkanalyzer | Faster | biopsy memory | apkanalyzer memory | biopsy cores | apkanalyzer cores |")
	fmt.Println("|---|---|--:|--:|--:|--:|--:|--:|--:|")
	for _, apk := range flag.Args() {
		info, err := os.Stat(apk)
		if err != nil {
			log.Fatal(err)
		}
		name := fmt.Sprintf("%s, %d MB", strings.TrimSuffix(filepath.Base(apk), ".apk"), info.Size()>>20)
		for _, command := range commands {
			args := append(strings.Fields(command), apk)
			ours := measure(*biopsy, args, *runs)
			theirs := measure(*apkanalyzer, args, *runs)
			fmt.Printf("| %s | `%s` | %s | %s | %.1fx | %d MB | %d MB | %.1f | %.1f |\n", name, command,
				milliseconds(ours.time), milliseconds(theirs.time), float64(theirs.time)/float64(ours.time),
				ours.memory>>20, theirs.memory>>20, ours.cores, theirs.cores)
		}
	}
}

func milliseconds(d time.Duration) string {
	return fmt.Sprintf("%.1f ms", float64(d.Microseconds())/1000)
}

// measure returns the median time and cores, and the highest memory use of all runs.
func measure(program string, args []string, runs int) result {
	run(program, args)
	times := make([]time.Duration, 0, runs)
	cores := make([]float64, 0, runs)
	var memory int64
	for range runs {
		r := run(program, args)
		times = append(times, r.time)
		cores = append(cores, r.cores)
		memory = max(memory, r.memory)
	}
	slices.Sort(times)
	slices.Sort(cores)
	return result{
		time:   (times[(runs-1)/2] + times[runs/2]) / 2,
		memory: memory,
		cores:  (cores[(runs-1)/2] + cores[runs/2]) / 2,
	}
}

func run(program string, args []string) result {
	cmd := exec.Command(program, args...)
	cmd.Stdout = io.Discard
	var problems strings.Builder
	cmd.Stderr = &problems
	start := time.Now()
	if err := cmd.Run(); err != nil {
		log.Fatalf("%s %s: %v\n%s", program, strings.Join(args, " "), err, problems.String())
	}
	took := time.Since(start)
	memory := cmd.ProcessState.SysUsage().(*syscall.Rusage).Maxrss
	if runtime.GOOS != "darwin" {
		memory *= 1024 // Linux counts in kilobytes.
	}
	// macOS leaves out the short helpers that the start script of apkanalyzer runs before Java.
	used := cmd.ProcessState.UserTime() + cmd.ProcessState.SystemTime()
	return result{time: took, memory: memory, cores: float64(used) / float64(took)}
}
