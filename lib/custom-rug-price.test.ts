import { describe, expect, it } from "vitest";
import {
  calculateCustomRugPriceCents,
  calculateCustomRugPriceRangeCents,
  normalizeCustomRugPricing,
} from "./custom-rug-price";

describe("calculateCustomRugPriceCents", () => {
  it("keeps the current height based price when width is missing", () => {
    expect(calculateCustomRugPriceCents(70)).toBe(55000);
  });

  it("uses the rug area when width is provided", () => {
    expect(calculateCustomRugPriceCents(70, 100)).toBe(55000);
    expect(calculateCustomRugPriceCents(70, 200)).toBe(84000);
  });

  it("uses the configured base price and rate", () => {
    expect(
      calculateCustomRugPriceCents(70, 200, {
        basePriceCents: 30000,
        rateCentsPerHeightCm: 600,
        largeAreaThresholdCm2: 100000,
        largeAreaSurchargeCents: 0,
      }),
    ).toBe(114000);
  });

  it("adds the configured surcharge at the large area threshold", () => {
    expect(
      calculateCustomRugPriceCents(100, 200, {
        basePriceCents: 24900,
        rateCentsPerHeightCm: 420,
        largeAreaThresholdCm2: 20000,
        largeAreaSurchargeCents: 30000,
      }),
    ).toBe(139000);
    expect(
      calculateCustomRugPriceCents(100, null, {
        basePriceCents: 24900,
        rateCentsPerHeightCm: 420,
        largeAreaThresholdCm2: 20000,
        largeAreaSurchargeCents: 30000,
      }),
    ).toBe(67000);
  });

  it("rejects dimensions outside the allowed range", () => {
    expect(calculateCustomRugPriceCents(70, 19)).toBeNull();
    expect(calculateCustomRugPriceCents(301, 100)).toBeNull();
  });
});

describe("normalizeCustomRugPricing", () => {
  it("falls back to the defaults when a setting is invalid", () => {
    expect(normalizeCustomRugPricing(30000, 0, 20000, 30000)).toEqual({
      basePriceCents: 24900,
      rateCentsPerHeightCm: 420,
      largeAreaThresholdCm2: 100000,
      largeAreaSurchargeCents: 0,
    });
  });
});

describe("calculateCustomRugPriceRangeCents", () => {
  it("returns the rounded twenty percent quote range", () => {
    expect(calculateCustomRugPriceRangeCents(55000)).toEqual({
      fromCents: 44000,
      toCents: 66000,
    });
  });
});
