import { createElement } from "lwc";
import ClaimDetailsForm from "c/claimDetailsForm";

function stubValidity(element, isValid) {
  const inputs = element.shadowRoot.querySelectorAll(
    "lightning-input, lightning-combobox, lightning-radio-group"
  );
  inputs.forEach((input) => {
    input.reportValidity = jest.fn().mockReturnValue(isValid);
  });
  return inputs;
}

describe("c-claim-details-form", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
  });

  it("does not dispatch next when validation fails", () => {
    const element = createElement("c-claim-details-form", {
      is: ClaimDetailsForm
    });
    document.body.appendChild(element);
    stubValidity(element, false);

    const handler = jest.fn();
    element.addEventListener("next", handler);

    const continueButton =
      element.shadowRoot.querySelectorAll("lightning-button")[1];
    continueButton.click();

    expect(handler).not.toHaveBeenCalled();
  });

  it("dispatches next with the entered details when validation passes", () => {
    const element = createElement("c-claim-details-form", {
      is: ClaimDetailsForm
    });
    element.initialValues = {
      region: "Northeast",
      recordTypeName: "Expedited"
    };
    document.body.appendChild(element);
    stubValidity(element, true);

    const handler = jest.fn();
    element.addEventListener("next", handler);

    const continueButton =
      element.shadowRoot.querySelectorAll("lightning-button")[1];
    continueButton.click();

    expect(handler).toHaveBeenCalledTimes(1);
    expect(handler.mock.calls[0][0].detail).toMatchObject({
      region: "Northeast",
      recordTypeName: "Expedited"
    });
  });

  it("dispatches back when the back button is clicked", () => {
    const element = createElement("c-claim-details-form", {
      is: ClaimDetailsForm
    });
    document.body.appendChild(element);

    const handler = jest.fn();
    element.addEventListener("back", handler);

    const backButton =
      element.shadowRoot.querySelectorAll("lightning-button")[0];
    backButton.click();

    expect(handler).toHaveBeenCalledTimes(1);
  });
});
