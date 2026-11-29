using DMS.DAL.DTOs;
using FluentValidation;

namespace DMS.Business.Models.Validation;

public class CreateShareRequestDtoValidator : AbstractValidator<CreateShareRequestDto>
{
    public CreateShareRequestDtoValidator()
    {
        RuleFor(x => x.DocumentId)
            .NotEmpty().WithMessage(ValidationMessages.Document.DocumentIdRequired);

        RuleFor(x => x.Username)
            .NotEmpty().WithMessage(ValidationMessages.User.UsernameRequired)
            .MaximumLength(20).WithMessage(ValidationMessages.User.UsernameMaxLength);
    }
}
