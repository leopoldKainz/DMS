using DMS.Business.Models.Validation;
using DMS.DAL.DTOs;
using FluentValidation.TestHelper;

namespace DMS.Business.Test;

public class CreateShareRequestDtoValidatorTests
{
    private CreateShareRequestDtoValidator _validator = null!;

    [SetUp]
    public void Setup()
    {
        _validator = new CreateShareRequestDtoValidator();
    }

    [Test]
    public void Validate_ValidShareRequestDto_PassesValidation()
    {
        // Arrange
        var validDto = new CreateShareRequestDto(Guid.NewGuid(), "anna");

        // Act
        var result = _validator.TestValidate(validDto);

        // Assert
        result.ShouldNotHaveAnyValidationErrors();
    }

    [Test]
    public void Validate_FaultyShareRequestDto_FailsValidation()
    {
        // Arrange: empty document ID and no username
        var faultyDto = new CreateShareRequestDto(Guid.Empty, "");

        // Act
        var result = _validator.TestValidate(faultyDto);

        // Assert
        result.ShouldHaveValidationErrorFor(x => x.DocumentId);
        result.ShouldHaveValidationErrorFor(x => x.Username);
    }
}
