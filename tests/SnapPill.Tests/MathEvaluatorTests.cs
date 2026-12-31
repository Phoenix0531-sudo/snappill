using SnapPill.Core;
using Xunit;

namespace SnapPill.Tests;

public class MathEvaluatorTests
{
    [Theory]
    [InlineData("(125,000 * 3) + 45,000", 420000)]
    [InlineData("2 + 3 * 4", 14)]
    [InlineData("(2 + 3) * 4", 20)]
    [InlineData("10 / 4", 2.5)]
    [InlineData("2 ^ 10", 1024)]
    [InlineData("100 × 2.5 =", 250)]
    [InlineData("15 ÷ 3", 5)]
    public void TryEvaluate_ValidExpressions_ReturnsExpected(string expr, double expected)
    {
        bool ok = MathEvaluator.TryEvaluate(expr, out double actual);
        Assert.True(ok);
        Assert.Equal(expected, actual, 6);
    }

    [Theory]
    [InlineData("2026")]
    [InlineData("2026-12-31")]
    [InlineData("31/12/2026")]
    [InlineData("0912-345-678")]
    [InlineData("hello + world")]
    [InlineData("10 / 0")]
    [InlineData("")]
    public void TryEvaluate_NonMathOrInvalid_ReturnsFalse(string expr)
    {
        Assert.False(MathEvaluator.TryEvaluate(expr, out _));
    }

    [Fact]
    public void FormatNumber_FormatsIntegersAndDecimalsCleanly()
    {
        Assert.Equal("420,000", MathEvaluator.FormatNumber(420000));
        Assert.Equal("2.5", MathEvaluator.FormatNumber(2.5));
    }
}
