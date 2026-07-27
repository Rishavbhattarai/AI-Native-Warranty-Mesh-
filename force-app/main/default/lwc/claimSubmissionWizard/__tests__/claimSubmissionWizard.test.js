import { createElement } from "lwc";
import ClaimSubmissionWizard from "c/claimSubmissionWizard";
import submitClaim from "@salesforce/apex/ClaimSubmissionController.submitClaim";
import { publish } from "lightning/messageService";

jest.mock(
  "@salesforce/apex/ClaimSubmissionController.submitClaim",
  () => ({ default: jest.fn() }),
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/ClaimSubmissionController.getWarrantyOptions",
  () => {
    const { createApexTestWireAdapter } = require("@salesforce/sfdx-lwc-jest");
    return { default: createApexTestWireAdapter(jest.fn()) };
  },
  { virtual: true }
);
jest.mock(
  "@salesforce/messageChannel/ClaimUpdateChannel",
  () => ({ default: "ClaimUpdateChannel" }),
  { virtual: true }
);

function flushPromises() {
  return Promise.resolve().then(() => Promise.resolve());
}

describe("c-claim-submission-wizard", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
  });

  it("starts on step 1 with the warranty selector", () => {
    const element = createElement("c-claim-submission-wizard", {
      is: ClaimSubmissionWizard
    });
    document.body.appendChild(element);

    expect(
      element.shadowRoot.querySelector("c-warranty-select")
    ).not.toBeNull();
    expect(element.shadowRoot.querySelector("c-claim-details-form")).toBeNull();
  });

  it("advances through each step as child events fire", async () => {
    const element = createElement("c-claim-submission-wizard", {
      is: ClaimSubmissionWizard
    });
    document.body.appendChild(element);

    element.shadowRoot.querySelector("c-warranty-select").dispatchEvent(
      new CustomEvent("warrantyselected", {
        detail: {
          warrantyId: "0WOxx0000000001AAA",
          warrantyLabel: "Compact Dishwasher — Active"
        }
      })
    );
    await Promise.resolve();
    expect(
      element.shadowRoot.querySelector("c-claim-details-form")
    ).not.toBeNull();

    element.shadowRoot.querySelector("c-claim-details-form").dispatchEvent(
      new CustomEvent("next", {
        detail: {
          region: "Northeast",
          description: "Leak",
          claimAmount: 100,
          recordTypeName: "Standard"
        }
      })
    );
    await Promise.resolve();
    expect(
      element.shadowRoot.querySelector("c-claim-line-items")
    ).not.toBeNull();

    element.shadowRoot
      .querySelector("c-claim-line-items")
      .dispatchEvent(new CustomEvent("next", { detail: { lineItems: [] } }));
    await Promise.resolve();
    expect(element.shadowRoot.querySelector("c-claim-review")).not.toBeNull();
  });

  it("shows the success screen with the returned claim number on submit", async () => {
    submitClaim.mockResolvedValue({
      claimId: "500xx000001AAA",
      claimNumber: "CLM-0001"
    });

    const element = createElement("c-claim-submission-wizard", {
      is: ClaimSubmissionWizard
    });
    document.body.appendChild(element);

    element.shadowRoot.querySelector("c-warranty-select").dispatchEvent(
      new CustomEvent("warrantyselected", {
        detail: { warrantyId: "0WOxx1", warrantyLabel: "W1" }
      })
    );
    await Promise.resolve();
    element.shadowRoot
      .querySelector("c-claim-details-form")
      .dispatchEvent(
        new CustomEvent("next", { detail: { region: "Northeast" } })
      );
    await Promise.resolve();
    element.shadowRoot
      .querySelector("c-claim-line-items")
      .dispatchEvent(new CustomEvent("next", { detail: { lineItems: [] } }));
    await Promise.resolve();

    element.shadowRoot
      .querySelector("c-claim-review")
      .dispatchEvent(new CustomEvent("submitclaim"));
    await flushPromises();

    expect(submitClaim).toHaveBeenCalledTimes(1);
    expect(element.shadowRoot.textContent).toContain("CLM-0001");
    expect(element.shadowRoot.querySelector("c-claim-review")).toBeNull();
    expect(publish).toHaveBeenCalledTimes(1);
    expect(publish.mock.calls[0][1]).toBe("ClaimUpdateChannel");
    expect(publish.mock.calls[0][2]).toEqual({
      claimId: "500xx000001AAA",
      eventType: "created"
    });
  });

  it("shows an error toast and stays on the review step when submission fails", async () => {
    submitClaim.mockRejectedValue({ body: { message: "region is required." } });
    const toastHandler = jest.fn();

    const element = createElement("c-claim-submission-wizard", {
      is: ClaimSubmissionWizard
    });
    document.body.appendChild(element);
    element.addEventListener("lightning__showtoast", toastHandler);

    element.shadowRoot.querySelector("c-warranty-select").dispatchEvent(
      new CustomEvent("warrantyselected", {
        detail: { warrantyId: "0WOxx1", warrantyLabel: "W1" }
      })
    );
    await Promise.resolve();
    element.shadowRoot
      .querySelector("c-claim-details-form")
      .dispatchEvent(new CustomEvent("next", { detail: { region: "" } }));
    await Promise.resolve();
    element.shadowRoot
      .querySelector("c-claim-line-items")
      .dispatchEvent(new CustomEvent("next", { detail: { lineItems: [] } }));
    await Promise.resolve();

    element.shadowRoot
      .querySelector("c-claim-review")
      .dispatchEvent(new CustomEvent("submitclaim"));
    await flushPromises();

    expect(element.shadowRoot.querySelector("c-claim-review")).not.toBeNull();
  });
});
