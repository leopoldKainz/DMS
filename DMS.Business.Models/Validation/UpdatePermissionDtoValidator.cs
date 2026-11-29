using DMS.DAL.DTOs;
using DMS.DAL.Enums;
using FluentValidation;

namespace DMS.Business.Models.Validation;

public class UpdatePermissionDtoValidator : AbstractValidator<UpdatePermissionDto>
{
    public UpdatePermissionDtoValidator()
    {
        RuleFor(x => x.Permission)
            .NotEmpty().WithMessage(ValidationMessages.ShareRequest.PermissionRequired)
            .IsEnumName(typeof(Permission), caseSensitive: false).WithMessage(ValidationMessages.ShareRequest.PermissionRequired);
    }
}
