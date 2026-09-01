package execute

import (
	"reflect"
	"testing"
)

func TestTofuArgsDriftUsesReadOnlyConfigurationPlan(t *testing.T) {
	got, err := tofuArgs("drift")
	if err != nil {
		t.Fatalf("tofuArgs(drift) returned an error: %v", err)
	}

	want := []string{
		"tofu",
		"plan",
		"-input=false",
		"-no-color",
		"-detailed-exitcode",
	}
	if !reflect.DeepEqual(got, want) {
		t.Fatalf("tofuArgs(drift) = %q, want %q", got, want)
	}
}
